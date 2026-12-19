{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotnix.paseo;
  format = pkgs.formats.json { };
  # Running esbuild directly under /nix/store scans the whole store.
  # Keep one local copy per store path, shared across activations.
  pluginPaths = lib.mapAttrsToList (_: plugin: "${plugin.source}") cfg.plugins;
  settings = format.generate "paseo-settings.json" cfg.settings;
in
{
  options.dotnix.paseo.settings = lib.mkOption {
    type = lib.types.attrsOf format.type;
    default = { };
    description = "Public settings merged into the mutable Paseo config at activation.";
  };

  config = lib.mkIf cfg.enable {
    home.activation.configurePaseo = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [[ -z "''${DRY_RUN:-}" ]]; then
        (
          set -eu
          umask 077
          dir="$HOME/.paseo"
          mkdir -p "$dir"
          file="$dir/config.json"
          if [[ -L "$file" ]]; then
            echo "Refusing to replace symlink $file" >&2
            exit 1
          fi
          root="$dir/dotnix-plugins"
          for src in ${lib.escapeShellArgs pluginPaths}; do
            dest="$root/''${src##*/}"
            if [[ ! -d "$dest" ]]; then
              mkdir -p "$root"
              stage=$(mktemp -d "$root/.stage.XXXXXX")
              trap 'rm -rf "$stage"' EXIT
              cp -R "$src/." "$stage/"
              ${pkgs.coreutils}/bin/mv -T "$stage" "$dest"
              trap - EXIT
            fi
          done
          tmp=$(mktemp "$dir/config.json.XXXXXX")
          trap 'rm -f "$tmp"' EXIT
          input=/dev/null
          if [[ -e "$file" ]]; then input="$file"; fi
          ${pkgs.jq}/bin/jq -es --arg root "$root" --argjson paths ${lib.escapeShellArg (builtins.toJSON pluginPaths)} --slurpfile patch ${settings} '
            if length == 0 then {}
            elif length == 1 and (.[0] | type == "object") then .[0]
            else error("Expected one Paseo configuration object") end
            | . * ($patch[0] | (.plugins[]?.path) |= (
                . as $src | if $paths | index($src) then
                  $root + "/" + ($src | split("/") | last)
                else . end
              ))
          ' "$input" > "$tmp"
          if ! ${pkgs.diffutils}/bin/cmp -s "$tmp" "$file"; then mv "$tmp" "$file"; fi
        )
      fi
    '';
  };
}
