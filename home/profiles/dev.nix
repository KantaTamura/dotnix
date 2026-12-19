{
  config,
  lib,
  pkgs,
  ...
}@args:
let
  isNixOS = pkgs.stdenv.hostPlatform.isLinux && args ? osConfig;
in
{
  options.dotnix.installDevTools = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Install development tools in the user profile.";
  };

  config.home.packages = lib.mkIf config.dotnix.installDevTools (
    with pkgs;
    [
      clang
      clang-tools
      cmake
      docker-compose
      gnumake
      go
      lua-language-server
      luarocks
      ninja
      nixd
      nodejs
      openssl
      rustup
      tree-sitter
      uv
    ]
    ++ lib.optional isNixOS pkg-config
  );

  config.programs.direnv = {
    enable = true;
    silent = true;
    nix-direnv.enable = true;
  };
}
