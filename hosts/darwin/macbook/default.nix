{
  hostName,
  lib,
  pkgs,
  ...
}:
{
  networking.hostName = hostName;

  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "antigravity-cli";
  environment.systemPackages = [ pkgs.antigravity-cli ];
}
