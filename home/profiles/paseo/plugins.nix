{ ... }:
{
  dotnix.paseo.pluginSources = import ./sources.nix;
  dotnix.paseo.plugins = {
    worktree-placement = {
      enable = true;
      source = ./plugins/worktree-placement;
    };

    better-paseo.enable = true;
    tree-sidebar.enable = true;
    genui.enable = true;

    sidechat.enable = true;
    progress.enable = true;
    slash-commands.enable = true;

    follow-up.enable = true;
    review-inbox.enable = true;
    better-paseo-antigravity.enable = true;
  };
}
