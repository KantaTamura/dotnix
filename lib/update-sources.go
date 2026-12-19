// Refresh one source catalog in the current dotnix checkout.
package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"maps"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
)

type Pin struct {
	Repo, Rev, URL, Hash, NpmDepsHash, ID, Subdir string
}

type Catalog map[string]Pin

func run(name string, args ...string) ([]byte, error) {
	cmd := exec.Command(name, args...)
	cmd.Stderr = os.Stderr
	return cmd.Output()
}

func decode[T any](name string, args ...string) (T, error) {
	var result T
	data, err := run(name, args...)
	if err != nil {
		return result, err
	}
	err = json.Unmarshal(data, &result)
	return result, err
}

func evaluate(path string) (Catalog, error) {
	return decode[Catalog]("nix", "eval", "--json", "--file", path)
}

const github = "https://codeload.github.com/"
const npm = "https://registry.npmjs.org/"

func latest(pin Pin) (Pin, error) {
	if strings.HasPrefix(pin.URL, npm) {
		base, _, ok := strings.Cut(pin.URL, "/-/")
		if !ok {
			return pin, fmt.Errorf("invalid npm URL")
		}
		meta, err := decode[struct{ Version string }]("curl", "-fsSL", "--retry", "3", base+"/latest")
		if err != nil {
			return pin, err
		}
		if !regexp.MustCompile("^[0-9A-Za-z.+-]+$").MatchString(meta.Version) {
			return pin, fmt.Errorf("invalid npm version")
		}
		pin.URL = base + "/-/" + filepath.Base(base) + "-" + meta.Version + ".tgz"
		return pin, nil
	}
	repo := pin.Repo
	base, _, gist := strings.Cut(pin.URL, "/raw/")
	var rev string
	if gist {
		meta, err := githubAPI[struct{ History []struct{ Version string } }]("gists/" + filepath.Base(base))
		if err != nil {
			return pin, err
		}
		if len(meta.History) > 0 {
			rev = meta.History[0].Version
		}
	} else {
		if repo == "" {
			prefix, _, ok := strings.Cut(pin.URL, "/tar.gz/")
			if !ok || !strings.HasPrefix(prefix, github) {
				return pin, fmt.Errorf("unsupported source")
			}
			repo = strings.TrimPrefix(prefix, github)
		}
		meta, err := githubAPI[struct{ SHA string }]("repos/" + repo + "/commits/HEAD")
		if err != nil {
			return pin, err
		}
		rev = meta.SHA
	}
	if !regexp.MustCompile("^[a-f0-9]{40}$").MatchString(rev) {
		return pin, fmt.Errorf("invalid revision")
	}
	switch {
	case gist:
		pin.URL = base + "/raw/" + rev + "/" + filepath.Base(pin.URL)
	case pin.Repo != "":
		pin.Rev = rev
	default:
		pin.URL = github + repo + "/tar.gz/" + rev
	}
	return pin, nil
}

func refresh(name string, old Pin, plugins bool, tmp string) (Pin, error) {
	pin, err := latest(old)
	if err != nil || pin == old {
		return pin, err
	}
	args := []string{"store", "prefetch-file", "--json"}
	url := pin.URL
	if pin.Repo != "" {
		args = append(args, "--unpack")
		url = github + pin.Repo + "/tar.gz/" + pin.Rev
	}
	data, err := decode[struct{ Hash, StorePath string }]("nix", append(args, url)...)
	if err != nil {
		return pin, err
	}
	pin.Hash = data.Hash
	if !plugins {
		return pin, nil
	}
	member := func(file string) ([]byte, error) {
		return run("tar", "-xOzf", data.StorePath, "--wildcards", "--no-wildcards-match-slash", "*/"+filepath.Join(pin.Subdir, file))
	}
	manifest, err := member("paseo-plugin.json")
	if err != nil {
		return pin, err
	}
	var plugin struct{ ID string }
	if err = json.Unmarshal(manifest, &plugin); err != nil {
		return pin, err
	}
	id := pin.ID
	if id == "" {
		id = name
	}
	if plugin.ID != id {
		return pin, fmt.Errorf("expected plugin %s, got %s", id, plugin.ID)
	}
	if pin.NpmDepsHash != "" {
		lock, err := member("package-lock.json")
		if err != nil {
			return pin, err
		}
		path := filepath.Join(tmp, "package-lock.json")
		if err = os.WriteFile(path, lock, 0600); err != nil {
			return pin, err
		}
		hash, err := run("prefetch-npm-deps", path)
		if err != nil {
			return pin, err
		}
		pin.NpmDepsHash = strings.TrimSpace(string(hash))
		if !strings.HasPrefix(pin.NpmDepsHash, "sha256-") {
			return pin, fmt.Errorf("invalid npm dependency hash")
		}
	}
	return pin, nil
}

func update(profile string) error {
	dir := filepath.Join("home/profiles", profile)
	path := filepath.Join(dir, "sources.nix")
	original, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	pins, err := evaluate(path)
	if err != nil {
		return err
	}
	tmp, err := os.MkdirTemp(dir, ".update-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(tmp)
	text := string(original)
	for _, name := range slices.Sorted(maps.Keys(pins)) {
		fmt.Println("Checking", name)
		old := pins[name]
		pin, err := refresh(name, old, profile == "paseo", tmp)
		if err != nil {
			return fmt.Errorf("%s: %w", name, err)
		}
		for key, pair := range map[string][2]string{
			"url": {old.URL, pin.URL}, "rev": {old.Rev, pin.Rev},
			"hash": {old.Hash, pin.Hash}, "npmDepsHash": {old.NpmDepsHash, pin.NpmDepsHash},
		} {
			if pair[0] == pair[1] {
				continue
			}
			field := func(value string) string { return fmt.Sprintf("%s = %q;", key, value) }
			before := field(pair[0])
			if strings.Count(text, before) != 1 {
				return fmt.Errorf("ambiguous or missing field %s.%s", name, key)
			}
			text = strings.Replace(text, before, field(pair[1]), 1)
		}
		pins[name] = pin
	}
	if text == string(original) {
		fmt.Println("Already up to date")
		return nil
	}
	candidate := filepath.Join(tmp, "sources.nix")
	if err = os.WriteFile(candidate, []byte(text), 0644); err != nil {
		return err
	}
	actual, err := evaluate(candidate)
	if err != nil {
		return err
	}
	current, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	if !maps.Equal(actual, pins) || !bytes.Equal(current, original) {
		return fmt.Errorf("catalog validation failed or file changed during update")
	}
	return os.Rename(candidate, path)
}

func main() {
	if err := update(os.Args[1]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

// Keep credentials inside gh. Public sources also work without a login.
var authenticated = exec.Command("gh", "auth", "token", "--hostname", "github.com").Run() == nil

func githubAPI[T any](endpoint string) (T, error) {
	if authenticated {
		return decode[T]("gh", "api", "--hostname", "github.com", endpoint)
	}
	result, err := decode[T]("curl", "-fsSL", "--retry", "3", "https://api.github.com/"+endpoint)
	if err != nil {
		return result, fmt.Errorf("anonymous GitHub request failed (use gh auth login --hostname github.com for higher limits): %w", err)
	}
	return result, nil
}
