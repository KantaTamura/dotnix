{ ... }:
{
  imports = [
    ../../modules/paseo
    ./plugins.nix
  ];
  dotnix.paseo = {
    enable = true;
    settings.pluginsEnabled = true;
  };
}
