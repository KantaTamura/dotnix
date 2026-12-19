{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    codex = {
      url = "github:sadjow/codex-cli-nix";
      inputs.flake-utils.follows = "flake-utils";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      flake-utils,
      home-manager,
      nix-darwin,
      ...
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      eachSystem = flake-utils.lib.eachSystem supportedSystems;

      mkNixosSystem = import ./lib/mkNixosSystem.nix {
        inherit
          inputs
          self
          nixpkgs
          home-manager
          ;
      };
      mkDarwinSystem = import ./lib/mkDarwinSystem.nix {
        inherit
          inputs
          self
          nixpkgs
          nix-darwin
          home-manager
          ;
      };
      mkHome = import ./lib/mkHome.nix {
        inherit
          inputs
          self
          nixpkgs
          home-manager
          ;
      };
    in
    eachSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
        };
        updateSources = pkgs.runCommand "update-sources" { nativeBuildInputs = [ pkgs.go ]; } ''
          export GOCACHE="$TMPDIR/go-cache"
          go build -trimpath -o "$out" ${./lib/update-sources.go}
        '';
        updater = name: profile: {
          type = "app";
          program = pkgs.lib.getExe (
            pkgs.writeShellApplication {
              inherit name;
              runtimeInputs = with pkgs; [
                curl
                gh
                gnutar
                gzip
                prefetch-npm-deps
              ];
              text = "exec ${updateSources} ${profile}";
            }
          );
        };
        mkHomeTestVm = import ./lib/mkHomeTestVm.nix {
          inherit
            inputs
            self
            nixpkgs
            home-manager
            ;
        };
      in
      {
        apps.update-paseo-plugins = updater "update-paseo-plugins" "paseo";
        apps.update-skills = updater "update-skills" "ai";
        formatter = pkgs.nixfmt-tree;
      }
      // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        packages.home-manager-vm =
          (mkHomeTestVm {
            inherit system;
            hostName = "home-manager-vm";
            userName = "kanta";
            homeDirectory = "/home/kanta";
          }).config.system.build.vm;
      }
    )
    // {
      nixosConfigurations = {
        ms-a2 = mkNixosSystem {
          system = "x86_64-linux";
          hostName = "ms-a2";
          userName = "kanta";
          homeDirectory = "/home/kanta";
        };
      };

      darwinConfigurations = {
        macbook = mkDarwinSystem {
          system = "aarch64-darwin";
          hostName = "macbook";
          userName = "kanta";
          homeDirectory = "/Users/kanta";
        };
      };

      homeConfigurations = {
        arch = mkHome {
          system = "x86_64-linux";
          username = "kanta";
          homeDirectory = "/home/kanta";
          extraModules = [
            ./home/users/kanta
            ./home/profiles/linux-desktop.nix
            {
              dotnix.installWezterm = false;
              dotnix.installDevTools = false;
            }
          ];
        };

        kanta = mkHome {
          system = "x86_64-linux";
          username = "kanta";
          homeDirectory = "/home/kanta";
          extraModules = [
            ./home/users/kanta
          ];
        };
      };
    };
}
