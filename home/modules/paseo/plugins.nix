{
  config,
  lib,
  pkgs,
  ...
}:
let
  sources = cfg.pluginSources;
  cfg = config.dotnix.paseo;
in
{
  options.dotnix.paseo.pluginSources = lib.mkOption {
    type = lib.types.attrsOf (lib.types.attrsOf lib.types.str);
    default = { };
    description = "Pinned archives indexed by the plugin option name.";
  };

  options.dotnix.paseo.plugins = lib.mkOption {
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }: {
          options = {
            enable = lib.mkEnableOption "this Paseo plugin";
            source = lib.mkOption {
              type = lib.types.either lib.types.path lib.types.package;
              default = pkgs.callPackage ./package.nix {
                inherit name;
                spec = sources.${name};
              };
              description = "Local plugin directory or pinned Nix source.";
            };
          };
        }
      )
    );
  };

  config = lib.mkIf (cfg.enable && cfg.plugins != { }) {
    dotnix.paseo.settings.plugins = lib.mapAttrs' (
      name: plugin:
      lib.nameValuePair (sources.${name}.id or name) {
        source = "directory";
        path = "${plugin.source}";
        enabled = plugin.enable;
      }
    ) cfg.plugins;
  };
}
