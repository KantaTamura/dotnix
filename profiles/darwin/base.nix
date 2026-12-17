{
  self,
  userName,
  homeDirectory,
  ...
}:
let
  mkLoginApp = appName: {
    script = ''
      /usr/bin/open -gja "${appName}"
    '';
    serviceConfig.RunAtLoad = true;
  };
in
{
  imports = [
    (self + /modules/common/fonts.nix)
    (self + /modules/common/nix.nix)
  ];

  users.users."${userName}".home = homeDirectory;
  system.primaryUser = userName;

  # nix-darwin uses a separate numeric state version from NixOS/Home Manager.
  system.stateVersion = 6;

  security.pam.services.sudo_local = {
    # Touch ID makes frequent sudo use much less annoying on a laptop.
    touchIdAuth = true;
    # This keeps Touch ID working inside tmux or other reattached shells.
    reattach = true;
  };

  programs.zsh.enable = true;

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      # Preserve apps installed outside this configuration, including App Store apps.
      cleanup = "none";
    };
    # Include casks with their own update mechanism, such as Raycast.
    greedyCasks = true;

    taps = [
      "FelixKratz/formulae"
      "koekeishiya/formulae"
      "malpern/tap"
      "nikitabobko/tap"
    ];

    brews = [
      {
        name = "koekeishiya/formulae/skhd";
        trusted = true;
      }
      {
        name = "felixkratz/formulae/sketchybar";
        trusted = true;
      }
      {
        name = "malpern/tap/sketchybar-toggle";
        trusted = true;
      }
      {
        name = "ollama";
        start_service = true;
      }
    ];

    casks = [
      "1password"
      "aerospace"
      "alt-tab"
      "chatgpt"
      "discord"
      "google-chrome"
      "karabiner-elements"
      "microsoft-excel"
      "microsoft-powerpoint"
      "microsoft-word"
      "obsidian"
      "paseo"
      "raycast"
      "scroll-reverser"
      "slack"
      "steam"
      "tailscale-app"
      "thunderbird"
    ];

    masApps = {
      "1Password for Safari" = 1569813296;
    };
  };

  launchd.user.agents = {
    "1password" = mkLoginApp "1Password";
    aerospace = mkLoginApp "AeroSpace";
    alt-tab = mkLoginApp "AltTab";
    raycast = mkLoginApp "Raycast";
    scroll-reverser = mkLoginApp "Scroll Reverser";
    sketchybar-toggle.serviceConfig = {
      ProgramArguments = [ "/opt/homebrew/bin/sketchybar-toggle" ];
      RunAtLoad = true;
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 5;
      WorkingDirectory = "/tmp";
      StandardOutPath = "/tmp/sketchybar-toggle.log";
      StandardErrorPath = "/tmp/sketchybar-toggle.log";
    };
  };

  system.activationScripts.postActivation.text = ''
    install -d -o ${userName} "${homeDirectory}/Pictures/Screenshots"

    # Free Cmd-Shift-3/4/5 for AeroSpace while preserving other system shortcuts.
    /usr/bin/sudo -u ${userName} /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add \
      28 '<dict><key>enabled</key><false/></dict>' \
      30 '<dict><key>enabled</key><false/></dict>' \
      184 '<dict><key>enabled</key><false/></dict>'

    # Reload the saved shortcuts in the logged-in user's WindowServer session.
    if /bin/launchctl print "gui/$(id -u ${userName})" >/dev/null 2>&1; then
      /bin/launchctl asuser "$(id -u ${userName})" /usr/bin/sudo -u ${userName} \
        /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    fi
  '';

  system.defaults = {
    CustomUserPreferences = {
      "com.pilotmoon.scroll-reverser" = {
        InvertScrollingOn = true;
        ReverseMouse = true;
        ReverseTrackpad = false;
        ReverseX = false;
        ReverseY = true;
      };
    };

    NSGlobalDomain = {
      # Full keyboard access makes dialogs easier to operate without the mouse.
      AppleKeyboardUIMode = 3;
      # Disabling press-and-hold restores normal key repeat in editors.
      ApplePressAndHoldEnabled = false;
      # Faster repeat feels better for Vim and general text editing.
      InitialKeyRepeat = 15;
      KeyRepeat = 2;
      # macOS text substitutions tend to get in the way for code and terminals.
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticDashSubstitutionEnabled = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticQuoteSubstitutionEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
      # Autohide the menu bar to maximize usable screen space.
      _HIHideMenuBar = true;
      # Save dialogs are more usable when expanded by default.
      NSNavPanelExpandedStateForSaveMode = true;
      NSNavPanelExpandedStateForSaveMode2 = true;
      # Function keys default to F1-F12 so terminal/editor shortcuts behave consistently.
      "com.apple.keyboard.fnState" = true;
    };

    dock = {
      # Autohide frees vertical space on a laptop display.
      autohide = true;
      autohide-delay = 0.0;
      # Avoid macOS reshuffling Spaces based on recent use.
      mru-spaces = false;
      # Work around tiny Mission Control previews when using AeroSpace.
      expose-group-apps = true;
      # Minimize into the app icon keeps the Dock tidier.
      minimize-to-application = true;
      showhidden = true;
    };

    finder = {
      # File extensions and the path bar reduce ambiguity when moving files around.
      AppleShowAllExtensions = true;
      ShowPathbar = true;
      ShowStatusBar = true;
      FXDefaultSearchScope = "SCcf";
      FXEnableExtensionChangeWarning = false;
      # Allow quitting Finder to fully restart it when settings get weird.
      QuitMenuItem = true;
      _FXShowPosixPathInTitle = true;
      _FXSortFoldersFirst = true;
    };

    trackpad = {
      # Tap-to-click and three-finger drag are common quality-of-life tweaks.
      Clicking = true;
      TrackpadThreeFingerDrag = true;
      TrackpadRightClick = true;
    };

    screencapture = {
      # PNG is predictable when sharing screenshots in docs or issues.
      type = "png";
      location = "${homeDirectory}/Pictures/Screenshots";
    };

    controlcenter = {
      # Battery percentage is useful on a laptop; Sound is usually noise.
      BatteryShowPercentage = true;
      Sound = false;
    };
  };
}
