{ self, ... }:
{
  imports = [
    ./ai
    ./paseo
    (self + /home/profiles/cli.nix)
    (self + /home/profiles/dev.nix)
  ];
}
