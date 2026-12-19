{ lib, ... }:
{
  imports = [
    ./settings.nix
    ./plugins.nix
  ];
  options.dotnix.paseo.enable = lib.mkEnableOption "Paseo configuration";
}
