# dotnix

This repository contains my Nix-managed system and user configuration.

## Layout

- `flake.nix`: flake inputs and top-level outputs
- `lib/`: builders for NixOS, Home Manager, and nix-darwin
- `modules/common/`: cross-platform modules
- `modules/nixos/`: NixOS-only modules
- `profiles/`: reusable system profiles
- `hosts/nixos/`: machine-specific host definitions
- `docs/`: service-specific setup and maintenance guides
- `home/`: Home Manager profiles and per-user modules

## Initial Setup

### Install Nix

If Nix is not installed yet, install it with the official Nix installer before using any flake output from this repository.

On macOS, the official manual recommends the multi-user install:

```bash
bash <(curl -L https://nixos.org/nix/install) --daemon
```

On non-NixOS Linux, install Nix first as well. If the machine supports the multi-user install, prefer that; otherwise use the mode described in the official Nix manual for your environment.

After installation, open a new shell and confirm that Nix is available:

```bash
nix --version
```

## Usage

### NixOS

Apply a host from this repository directly:

```bash
sudo nixos-rebuild switch --flake github:KantaTamura/dotnix#ms-a2
```

For Home Assistant setup and maintenance on `ms-a2`, see
[Home Assistant](docs/home-assistant.md).

### Home Manager

Apply the standalone Home Manager configuration:

```bash
home-manager switch --flake github:KantaTamura/dotnix#kanta
```

If Home Manager is not installed yet, run it through Nix:

```bash
nix run github:nix-community/home-manager -- switch --flake github:KantaTamura/dotnix#kanta
```

The `kanta` Home Manager profile installs and configures the user environment that used to be provisioned manually, including:

- `git`, `neovim`, `lazygit`, `zsh`
- `starship`, `zoxide`, `eza`, `bat`, `fd`, `fzf`, `fastfetch`
- `direnv`, `nix-direnv`
- development tools such as `clang`, `cmake`, `ninja`, `pkg-config` (NixOS only), `openssl`, `go`, `rustup`, `uv`, `luarocks`, `tree-sitter`, `nixd`

The following still need to be handled outside Home Manager:

- changing the login shell with `chsh`
- OS locale generation and other root-owned system settings
- installing and selecting a Rust toolchain with `rustup`

`rustup` itself is installed by Home Manager, but Rust toolchains are intentionally not installed during Home Manager activation because that would perform network access outside Nix's store-managed build model. After applying the Home Manager or nix-darwin configuration, install the stable toolchain manually when needed:

```bash
rustup default stable
```

The `arch` profile disables global development tools with `dotnix.installDevTools = false` and keeps `direnv` and `nix-direnv`. Use each repository’s flake with `nix develop` or `use flake` in `.envrc`. Run `paru` outside dev shells so AUR builds use the system toolchain.

### AI clients

Home Manager configures Codex, Claude Code, Antigravity CLI and OpenCode.
Edit `home/profiles/ai/default.nix` to select the 22 shared skills and nine
MCP servers. Each client gets its own selections in addition to the common
lists. For example, add this alongside `dotnix.ai.common` to enable Terraform
only in Codex.

```nix
dotnix.ai.codex.mcp = [ "terraform" ];
```

The client keys are `codex`, `claude`, `antigravity` and `opencode`. Firecrawl,
Terraform and Sequential Thinking are available in the catalog but disabled by
default. The host and CLI profiles still supply the executables.

#### Skills

Home Manager links individual directories. Before the first switch, back up
any conflicting manual installs outside the skill roots. Check
`~/.agents/skills`, `~/.claude/skills`, `~/.gemini/config/skills`,
`~/.codex/skills` and `~/.config/opencode/skills` for duplicates. OpenCode
also reads the first two roots. Check for a manually installed
`~/.local/share/gh/extensions/gh-stack/gh-stack` before enabling the extension.
Paseo manages its own skills. The retired `commit-rule` remains excluded.

The common profile includes all seven skills from the pinned revision of
`spacecubics/sc-skills`. Only `commit-changes` has local overrides.
Nix requires Git HTTPS access to the private repository on first evaluation.
Nix stores the checkout in the local Nix store, readable by local users.
Keep it out of public caches. Back up `~/.codex/skills/commit-changes` outside the skill
roots before switching to avoid loading the old rules alongside the new ones.
The local DCO section treats an explicit commit request as permission to
sign off those commits with your Git identity. Explicit commit and push requests
also cover identifiers required by the change at the intended destination
without a separate disclosure prompt. Review both overrides when updating
the pinned revision.

Declare skill paths in `home/profiles/ai/skills.nix`. Local skills can use
`../../../skills/<name>`. Pin public repositories in `sources.nix` using a
full revision and the hash from
`nix store prefetch-file --unpack --json https://codeload.github.com/OWNER/REPO/tar.gz/REV`.
Update the Gist URL and file hash together.

#### MCP

Home Manager distributes shared definitions via `programs.mcp.servers`.
The local GitHub MCP server uses the active GitHub CLI account. Run
`gh auth login --hostname github.com` once per host if needed. At startup
the wrapper obtains the token with `gh auth token` and passes it to the
server with the same permissions as the CLI. Restart the server after
switching accounts. No token is stored in Nix or exported by the shell.

When migrating from the previous remote GitHub configuration, run
`agy mcp remove github` before switching to clear the old URL and headers
from Antigravity's writable configuration. Codex clears the HTTP fields
when switching to stdio.

Sign in to Notion using OAuth. Serena and Chrome DevTools fetch versioned packages
through uvx and npx at first use. Chrome DevTools needs Chrome installed.

Back up writable configuration before the first switch. Close clients before
switching and start a fresh shell afterward.

- Codex and Antigravity merge declarations into writable files. Declared
  fields win on conflicts. Rewriting can discard comments and formatting.
  Removing a declaration stops future merges for that entry but leaves the
  saved server in place. After switching, run `codex mcp remove NAME` or
  `agy mcp remove NAME` for each retired server as needed.
- Claude Code loads the Home Manager personal plugin under
  `~/.claude/skills/claude-code-home-manager`. OpenCode reads a separate
  `home-manager.json` via `OPENCODE_CONFIG`. These generated layers follow
  the current selection. Check for duplicate manual registrations separately.

Verify registrations with `codex mcp list`, `claude mcp list`, `agy mcp list`
and `opencode mcp list`.

### nix-darwin

This repository now exposes a Darwin host named `macbook` for Apple Silicon Macs.

Recommended initial setup on a fresh Mac:

1. Install Apple's Command Line Tools first:

```bash
xcode-select --install
```

This installs the basic macOS development toolchain such as `git`, `clang`, `make`, `xcrun`, and SDK headers. For terminal-based development this is usually enough. Install the full Xcode app only if you need the IDE, simulators, or tools such as `xcodebuild`.

2. Install Nix with the official installer:

```bash
bash <(curl -L https://nixos.org/nix/install) --daemon
```

3. Install Homebrew if it is not installed yet:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

The nix-darwin `homebrew.enable` option manages packages through an existing `brew` installation. It does not install Homebrew itself, so this step is required before enabling Homebrew casks or formulae in the Darwin profile.

Recent Homebrew releases require explicit trust before loading formulae from non-official taps. The Darwin profile declares formula-level trust in the generated Brewfile, so no separate `brew trust` command is required.

4. Apply the Darwin configuration for the first time:

```bash
sudo nix run github:nix-darwin/nix-darwin/master#darwin-rebuild -- switch --flake github:KantaTamura/dotnix#macbook
```

This bootstrap step is needed because `nix-darwin` is not installed on a fresh Mac, so `darwin-rebuild` is not yet available in `PATH`.

The published `macbook` host currently targets Apple Silicon. If the Mac is Intel or you want to customize the host locally, clone the repository and edit [`flake.nix`](/flake.nix) before switching.

After the first switch, `darwin-rebuild` should be available in your environment, so later updates can be applied with:

```bash
sudo darwin-rebuild switch --flake github:KantaTamura/dotnix#macbook
```

The Darwin profile includes a few opinionated defaults in [`profiles/darwin/base.nix`](/profiles/darwin/base.nix), each documented inline:

- Touch ID for `sudo`
- faster key repeat and disabled smart substitutions for coding
- Dock autohide and stable Spaces ordering
- Finder path/status bars and always-visible file extensions
- tap-to-click and three-finger drag
- screenshot output under `~/Pictures/Screenshots`

### Paseo

The shared Home Manager profile in `home/profiles/paseo` enables plugins and
places new worktrees in `<checkout>/worktree.local/<slug>`. The global Git
ignore covers `*.local`. Creating from a checkout directly under
`worktree.local` reuses its parent. Existing worktrees stay where they are.
Paseo rejects an occupied destination and removes managed worktrees on archive.

Activation recursively merges `dotnix.paseo.settings` into
`~/.paseo/config.json`. Arrays are replaced. Other keys remain editable.
Keep secrets out of Nix settings. Review existing plugins before switching
because the global switch enables trusted code with your account permissions.
Activation does not restart the daemon. After switching, run `paseo reload --json`
and check `paseo plugin ls` for a running `worktree-placement` on Paseo 0.21.5
or newer.

#### Plugin catalog

All ten entries are enabled in `home/profiles/paseo/plugins.nix`. The option
name normally matches the manifest ID. Side Chat uses `paseo-sidechat` in
Paseo. The local Worktree Placement plugin uses a directory source.

| Option | Plugin | Purpose |
| --- | --- | --- |
| `worktree-placement` | Worktree Placement | Keep checkouts under `worktree.local` |
| `better-paseo` | Better Paseo | Tasks board and chat rendering |
| `tree-sidebar` | Tree Sidebar | Group agents under their parents |
| `genui` | Generative UI | Interactive responses |
| `sidechat` | Side Chat | Ask side questions and fork sessions |
| `progress` | Progress | Show steps reported by agents |
| `slash-commands` | Slash Commands | Reuse Markdown prompts |
| `follow-up` | Follow-up | Collect decisions and follow-up work across hosts |
| `review-inbox` | Review Inbox | Track GitHub reviews and assigned work |
| `better-paseo-antigravity` | Better Paseo Antigravity | Antigravity provider and usage reporting |

Use Node.js 22.18+ on the daemon host. Make `agy` available for Antigravity.
Follow-up supports authenticated `gh` or `glab` for PRs or merge requests.
Send to Paseo is optional and is not installed here. Review Inbox uses
`gh` and can send PR content to Claude via `claude` for summaries even with
automatic reviews off (the default). Check account access before activation.

To disable one plugin, set its `enable` to `false`, activate and reload.
Keep that entry until the change has reached every host. Omitting a key
preserves its previous value. To add a local plugin, set its `source` to
the directory containing `paseo-plugin.json`.

For external plugins, edit `home/profiles/paseo/sources.nix`. Pin the full
Git commit or npm version in the archive URL. Use `nix store prefetch-file
--json URL` to obtain the archive hash. Verify the manifest ID, any plugin
subdirectory and build steps. For npm installs, refresh `npmDepsHash` with
`prefetch-npm-deps package-lock.json` from the extracted plugin. Nix builds
the plugin before activation. Activation copies each build once to
`~/.paseo/dotnix-plugins/` so the plugin loader avoids scanning the Nix
store. Previous builds remain available for rollback. Test updates with an isolated daemon before
switching. The global plugin setting also affects unmanaged entries.

## Update Packages

Package versions are pinned by [`flake.lock`](/flake.lock). To update the pinned
Nix inputs, run the update from a local clone:

```bash
nix flake update
nix run .#update-paseo-plugins
nix run .#update-skills
```

The two apps refresh their respective `sources.nix` files from the default
GitHub branches, latest Gist revision and npm `latest` tags. They recompute
archive and npm dependency hashes as needed. Local plugins stay unchanged.
Run from the repository root and review `git diff` before switching.
Both apps use your GitHub CLI login when available. Run
`gh auth login --hostname github.com` if anonymous requests hit the rate limit.

To update only one input, name it explicitly:

```bash
nix flake update nixpkgs
```

Check the updated flake before applying it:

```bash
nix flake show .
nix build .#homeConfigurations.kanta.activationPackage
```

Then apply the updated configuration for the target environment:

```bash
sudo nixos-rebuild switch --flake .#ms-a2
home-manager switch --flake .#kanta
sudo darwin-rebuild switch --flake .#macbook
```

On macOS, Homebrew itself is still installed outside Nix. The Brew formulae,
casks, and App Store apps listed in the Darwin profile are reconciled when the
Darwin configuration is applied. Every `darwin-rebuild switch` refreshes Homebrew
package information and upgrades declared packages, including casks with their
own update mechanism. Undeclared packages are left installed. Homebrew package
versions are not pinned by `flake.lock`.

## Verify

You can verify that the flake evaluates and builds the expected outputs without switching immediately.

Check the NixOS system build:

```bash
nix build github:KantaTamura/dotnix#nixosConfigurations.ms-a2.config.system.build.toplevel
```

Check the Home Manager activation package:

```bash
nix build github:KantaTamura/dotnix#homeConfigurations.kanta.activationPackage
```

Build a disposable NixOS VM that applies the current `home-manager` config for `kanta`:

```bash
nix build github:KantaTamura/dotnix#home-manager-vm
./result/bin/run-home-manager-vm-vm
```

The VM skips host-specific NixOS hardware settings and is intended only for checking the Home Manager environment. It autologins as `kanta`, and SSH is exposed on host port `2222`.

You can also log in over SSH:

```bash
ssh kanta@localhost -p 2222
```

The initial password for `kanta` is `nixos`.

To leave the VM cleanly, run `poweroff` inside the guest. To quit QEMU directly from the console, use `Ctrl-a x`.

Check available flake outputs:

```bash
nix flake show github:KantaTamura/dotnix
```

## Contributing

If you want to modify this repository, test local changes before publishing them, or adapt the Darwin host for a different machine, work from a local clone:

```bash
git clone https://github.com/KantaTamura/dotnix.git
cd dotnix
```

Useful local verification commands:

```bash
nix flake show .
nix build .#homeConfigurations.kanta.activationPackage
nix eval .#darwinConfigurations.macbook.config.system.build.toplevel.drvPath
```

To apply a local Darwin change from the clone before it is pushed:

```bash
sudo nix run github:nix-darwin/nix-darwin/master#darwin-rebuild -- switch --flake .#macbook
```
