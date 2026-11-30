{ self, ... }:
let
  configDirs = [
    "fcitx5"
    "foot"
    "fontconfig"
    "gtk-3.0"
    "hypr"
    "waybar"
    "rofi"
    "mako"
    "wlogout"
    "xdg-desktop-portal"
  ];
  configFiles = [
    "mimeapps.list"
    "user-dirs.dirs"
    "user-dirs.locale"
  ];
in
{
  # Desktop applications and services are provided by the host distribution.
  systemd.user.services.paseo = {
    Unit.Description = "Paseo Daemon";
    Service = {
      ExecStart = "%h/.local/bin/paseo daemon run";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };

  xdg.dataFile."wallpapers/cat-waves.png".source = self + /wallpapers/catppuccin/cat-waves.png;
  xdg.dataFile."fcitx5/themes/catppuccin-mocha-lavender".source =
    self + /themes/fcitx5/catppuccin-mocha-lavender;

  xdg.configFile = builtins.listToAttrs (
    map (name: {
      inherit name;
      value = {
        source = self + "/config/${name}";
        recursive = true;
      };
    }) configDirs
    ++ map (name: {
      inherit name;
      value.source = self + "/config/${name}";
    }) configFiles
  );
}
