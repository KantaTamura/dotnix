{ self, ... }:
let
  configDir = self + /config;
in
{
  xdg.configFile.aerospace = {
    source = configDir + "/aerospace";
    recursive = true;
  };

  xdg.configFile."karabiner/karabiner.json" = {
    source = configDir + "/karabiner/karabiner.json";
    force = true;
  };
}
