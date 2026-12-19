{ self, ... }:
{
  imports = [
    ./ai
    (self + /home/profiles/cli.nix)
    (self + /home/profiles/dev.nix)
  ];
}
