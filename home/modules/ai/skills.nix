{
  lib,
  pkgs,
  enabled,
  skills,
}:
let
  dirs = {
    codex = ".agents/skills";
    claude = ".claude/skills";
    antigravity = ".gemini/config/skills";
    opencode = ".config/opencode/skills";
  };
  # OpenCode also searches both user-level Codex and Claude skill roots.
  targets = enabled // {
    opencode.skills = lib.subtractLists (
      enabled.codex.skills ++ enabled.claude.skills
    ) enabled.opencode.skills;
  };
  active = name: lib.any (client: builtins.elem name client.skills) (builtins.attrValues enabled);
in
{
  home.file = lib.mkMerge (
    lib.mapAttrsToList (
      client: selection:
      lib.listToAttrs (
        map (
          name:
          lib.nameValuePair "${dirs.${client}}/${name}" {
            source = skills.${name};
          }
        ) selection.skills
      )
    ) targets
  );
  xdg.dataFile."gh/extensions/gh-stack/gh-stack" = lib.mkIf (active "gh-stack") {
    source = lib.getExe pkgs.gh-stack;
  };
}
