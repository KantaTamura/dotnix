{
  lib,
  config,
  pkgs,
  ...
}:
let
  clients = [
    "codex"
    "claude"
    "antigravity"
    "opencode"
  ];
  cfg = config.dotnix.ai;
  skills = import ../../profiles/ai/skills.nix { inherit lib pkgs; };
  servers = import ../../profiles/ai/mcp.nix { inherit lib pkgs; };
  selection =
    catalog:
    lib.mkOption {
      type = lib.types.listOf (lib.types.enum (builtins.attrNames catalog));
      default = [ ];
    };
  enabled = lib.genAttrs clients (client: {
    skills = lib.unique (cfg.common.skills ++ cfg.${client}.skills);
    mcp = lib.unique (cfg.common.mcp ++ cfg.${client}.mcp);
  });
in
{
  options.dotnix.ai = lib.genAttrs (clients ++ [ "common" ]) (_: {
    skills = selection skills;
    mcp = selection servers;
  });
  config = lib.mkMerge [
    (import ./skills.nix {
      inherit
        lib
        pkgs
        enabled
        skills
        ;
    })
    (import ./mcp.nix {
      common = cfg.common.mcp;
      inherit
        lib
        enabled
        servers
        ;
    })
  ];
}
