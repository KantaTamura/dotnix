{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotnix.paseo;
  format = pkgs.formats.json { };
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
          tmp=$(mktemp "$dir/config.json.XXXXXX")
          trap 'rm -f "$tmp"' EXIT
          input=/dev/null
          if [[ -e "$file" ]]; then input="$file"; fi
          ${pkgs.jq}/bin/jq -es --slurpfile patch ${settings} '
            if length == 0 then {}
            elif length == 1 and (.[0] | type == "object") then .[0]
            else error("Expected one Paseo configuration object") end
            | . * $patch[0]
          ' "$input" > "$tmp"
          if ! ${pkgs.diffutils}/bin/cmp -s "$tmp" "$file"; then mv "$tmp" "$file"; fi
        )
      fi
    '';
  };
}
