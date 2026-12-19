{ config, lib, ... }:
let
  cfg = config.dotnix.paseo;
in
{
  options.dotnix.paseo.plugins = lib.mkOption {
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          enable = lib.mkEnableOption "this Paseo plugin";
          source = lib.mkOption {
            type = lib.types.either lib.types.path lib.types.package;
            description = "Local plugin directory or pinned Nix source.";
          };
        };
      }
    );
  };

  config = lib.mkIf (cfg.enable && cfg.plugins != { }) {
    dotnix.paseo.settings.plugins = lib.mapAttrs (_: plugin: {
      source = "directory";
      path = "${plugin.source}";
      enabled = plugin.enable;
    }) cfg.plugins;
  };
}
