{
  self,
  hostName,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    (self + /hosts/nixos/${hostName}/hardware-configuration.nix)
    (self + /hosts/nixos/${hostName}/networking.nix)
  ];

  networking.hostName = hostName;
  networking.enableIPv6 = true;

  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "antigravity-cli"
      "claude-code"
      "obsidian-headless"
    ];
  environment.systemPackages = [
    pkgs.antigravity-cli
    pkgs.claude-code
    pkgs.obsidian-headless
  ];

  systemd.services.obsidian-sync = {
    description = "Obsidian Sync for the notes vault";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    unitConfig.ConditionPathIsDirectory = "/home/kanta/notes";
    serviceConfig = {
      User = "kanta";
      WorkingDirectory = "/home/kanta/notes";
      ExecStart = "${pkgs.obsidian-headless}/bin/ob sync --continuous";
      Restart = "on-failure";
      RestartSec = "30s";
    };
  };

  home-manager.users.kanta.systemd.user.services.paseo = {
    Unit.Description = "Paseo Daemon";
    Service = {
      ExecStart = "${pkgs.paseo}/bin/paseo daemon run";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    nssmdns6 = true;
    # UDP 5353 is already allowed only on the LAN interface below.
    openFirewall = false;
    settings = {
      server = {
        allow-interfaces = [ "enp3s0" ];
        use-ipv4 = true;
        use-ipv6 = true;
      };
      publish = {
        disable-publishing = false;
        publish-addresses = true;
      };
    };
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Home Assistant uses host networking to discover devices on the LAN.
  virtualisation.oci-containers = {
    backend = "docker";
    containers.matter-server = {
      image = "ghcr.io/matter-js/matterjs-server:1.4.0";
      autoStart = true;
      environment = {
        TZ = "Asia/Tokyo";
        STORAGE_PATH = "/data";
        LISTEN_ADDRESS = "127.0.0.1";
        PRIMARY_INTERFACE = "enp3s0";
      };
      volumes = [ "/var/lib/matter-server:/data" ];
      extraOptions = [
        "--network=host"
        "--stop-timeout=60"
      ];
    };
    containers.home-assistant = {
      image = "ghcr.io/home-assistant/home-assistant:2026.10.2";
      autoStart = true;
      environment.TZ = "Asia/Tokyo";
      volumes = [
        "/var/lib/home-assistant:/config"
        "/run/dbus:/run/dbus:ro"
      ];
      # Bluetooth discovery and adapter recovery through the host's BlueZ.
      capabilities = {
        NET_ADMIN = true;
        NET_RAW = true;
      };
      extraOptions = [
        "--network=host"
        "--stop-timeout=60"
      ];
    };
  };

  systemd.services.docker-home-assistant = {
    wants = [
      "bluetooth.service"
      "docker-matter-server.service"
    ];
    after = [
      "bluetooth.service"
      "dbus.service"
      "docker-matter-server.service"
    ];
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/home-assistant 0700 root root -"
    "d /var/lib/home-assistant/themes 0755 root root -"
    # The upstream Matter.js image runs as UID/GID 1000.
    "d /var/lib/matter-server 0700 1000 1000 -"
  ];

  networking.firewall = {
    interfaces.tailscale0.allowedTCPPorts = [ 6767 ];
    interfaces.enp3s0 = {
      allowedTCPPorts = [ 8123 ];
      allowedUDPPorts = [ 5353 ];
    };
    # Matter controllers use dynamic UDP ports for link-local communication.
    extraCommands = ''
      ip6tables -A nixos-fw -i enp3s0 -s fe80::/10 -p udp -j nixos-fw-accept
    '';
    extraStopCommands = ''
      ip6tables -D nixos-fw -i enp3s0 -s fe80::/10 -p udp -j nixos-fw-accept 2>/dev/null || true
    '';
  };

  system.stateVersion = "25.11";
}
