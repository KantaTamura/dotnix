{
  hostName,
  lib,
  pkgs,
  ...
}:
{
  networking.hostName = hostName;

  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "antigravity-cli"
      "claude-code"
    ];
  environment.systemPackages = [
    pkgs.antigravity-cli
    pkgs.claude-code
  ];
}
