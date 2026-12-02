{ pkgs, lib, osConfig, config, options, ... }:

lib.mkIf osConfig.mine.graphics.enable

(let

  # Create reusable browser metadata
  browsersNewInfo = map (eachBrowser: {
    name = "browser-${eachBrowser.name}";
    path = "${osConfig.mine.browser.name}-${eachBrowser.name}";
  }) osConfig.mine.browser.others;

  # Join default applications with the browser configuration
  defaultApplications = osConfig.mine.graphics.applications // {
    browser = "${(builtins.head browsersNewInfo).name}.desktop";
  };

  # Create the full default application list
  defaultMIMEs = lib.attrsets.zipAttrs (builtins.concatLists (lib.attrsets.mapAttrsToList
    (name: value:
      map
      (mime: { "${mime}" = defaultApplications."${name}"; })
      value
    )
    pkgs.reference.more.mimes));

  # Create the desktop entries for all the new browsers
  newBrowsersDesktops = (
    # Create Chromium applications from a list
    builtins.listToAttrs (lib.lists.imap0 (index: eachBrowser: let
      extraBrowserInfo = builtins.elemAt browsersNewInfo index;
      features = lib.concatStringsSep " " (
        (lib.optional (osConfig.mine.browser.enableFlags != [])
          "--enable-features=${pkgs.functions.validate (lib.concatStringsSep "," osConfig.mine.browser.enableFlags)}")
        ++
        (lib.optional (osConfig.mine.browser.disableFlags != [])
          "--disable-features=${pkgs.functions.validate (lib.concatStringsSep "," osConfig.mine.browser.disableFlags)}")
      );
    in {
      name = extraBrowserInfo.name;
      value = {
        name = pkgs.functions.capitaliseString (builtins.replaceStrings ["-"] [" "] extraBrowserInfo.name);
        comment = "Browser Customized ${pkgs.functions.capitaliseString eachBrowser.name}";
        exec = ''${pkgs.functions.validate osConfig.mine.browser.name} ${features} --class=${pkgs.functions.validate extraBrowserInfo.name} --user-data-dir=${pkgs.functions.validate config.xdg.configHome}/${pkgs.functions.validate extraBrowserInfo.path} %U'';
        icon = osConfig.mine.browser.icon;
        terminal = false;
        categories = [ "Network" "WebBrowser" ];
        settings.StartupWMClass = extraBrowserInfo.name;
      };
    }) osConfig.mine.browser.others)
  );

  # Set all the custom extensions for the browsers
  listBrowserExtensionFiles = let

    # Function for Chromium based browser extensions
    extensionJson = ext: browserName: let
      configDir = "${config.xdg.configHome}/${browserName}";
      updateUrl = (options.programs.chromium.extensions.type.getSubOptions []).updateUrl.default;
    in {
      name = "${configDir}/External Extensions/${ext}.json";
      value.text = builtins.toJSON {
        external_update_url = updateUrl;
      };
    };

  in lib.listToAttrs (builtins.concatLists (lib.lists.imap0
    (index: eachBrowser: map (eachExtension:
      extensionJson eachExtension (builtins.elemAt browsersNewInfo index).path
    ) eachBrowser.extensions)
    osConfig.mine.browser.others
  ));

  # Create chromium applications for frequently used websites
  customElectron = builtins.listToAttrs (map (eachEntry: {
    name = eachEntry.name;
    value = rec {
      name = pkgs.functions.capitaliseString (builtins.replaceStrings ["-"] [" "] eachEntry.name);
      comment = "${name} web page running as an application";
      exec = ''${pkgs.functions.validate osConfig.mine.browser.name} --user-data-dir=${pkgs.functions.validate config.xdg.configHome}/browser-apps/${pkgs.functions.validate eachEntry.name} --profile-directory=${pkgs.functions.validate eachEntry.name} --app=${pkgs.functions.validate eachEntry.url}'';
      icon = eachEntry.icon;
      terminal = false;
      categories = [ "Network" "WebBrowser" ];
      settings.StartupWMClass = let
        splitString = lib.lists.drop 1 (
          builtins.filter
          (each: !(builtins.elem each [ [] "" ]))
          (lib.strings.split "/" eachEntry.url)
        );
        fixedUrl = builtins.head splitString;
        after = lib.strings.concatStringsSep "_" (lib.lists.drop 1 splitString);
      in "chrome-${fixedUrl}__${after}-${eachEntry.name}";
    };
  }) osConfig.mine.browser.apps);

in {

  # All GNOME configuration
  dconf.settings = let

    # My default background
    backgroundPaths = let
      # Naming of files
      files = {
        light = "main-tiled-light.png";
        dark = "main-tiled-dark.png";
      };

      # Directory to all wallpapers
      wallpapersDir = "${pkgs.reference.projects.images}/wallpapers";

      # Function to generate the file URL
      genUrlPath = imagePath: let
        # Original wallpaper path
        source = "${wallpapersDir}/${imagePath}";

        # Generate a wallpaper if the image is tiled
        path =
          if pkgs.lib.hasInfix "tiled" imagePath then
            pkgs.runCommand "wallpaper-${imagePath}" {
              nativeBuildInputs = [pkgs.imagemagick];
            } ''
              magick -size 4608x4608 \
                "tile:${source}" "PNG:$out"
            ''
          else
            source;
      in
        "file://${path}";
    in {
      light = genUrlPath files.light;
      dark = genUrlPath files.dark;
    };

  in lib.mkMerge [

  # All easy to set configuration
  {

    "org/gnome/desktop/input-sources" = {
      sources = map (eachInput: (lib.hm.gvariant.mkTuple ["xkb" eachInput])) osConfig.mine.system.layout;
      xkb-options = [ "caps:ctrl_modifier" ];
    };
    "org/gnome/desktop/peripherals/touchpad" = {
      tap-to-click = true;
      two-finger-scrolling-enabled = true;
      click-method = "areas";
    };
    "org/gnome/desktop/peripherals/keyboard" = {
      numlock-state = osConfig.mine.graphics.numlock;
    };
    "org/gnome/shell".favorite-apps = map (each:
      if (builtins.hasAttr each defaultApplications) then
        builtins.getAttr each defaultApplications
      else
        each
    ) (osConfig.mine.graphics.favourites ++ osConfig.mine.graphics.favoured);
    "org/gnome/mutter" = {
      dynamic-workspaces = false;
      edge-tiling = true;
      workspaces-only-on-primary = true;
      attach-modal-dialogs = false;
      experimental-features = [ "scale-monitor-framebuffer" ];
    };
    "org/gnome/desktop/interface" = {

      # Cursor
      cursor-theme = osConfig.mine.graphics.cursor.name;
      cursor-size = lib.mkForce osConfig.mine.graphics.cursor.size;

      # Theming
      icon-theme = osConfig.mine.graphics.icon;
      gtk-theme = osConfig.mine.graphics.theme;
      # color-scheme = "default";  # We use the switch button

      # Colour
      accent-color = "slate";

      # Bar
      enable-hot-corners = false;
      clock-show-seconds = true;
      clock-show-weekday = true;
      show-battery-percentage = true;

      # Fonts
      font-antialiasing = "subpixel";
      font-hinting = "full";
      font-name = "Sans 10";
      document-font-name = "Sans 10";
      monospace-font-name = "Mono 10";

    };
    "org/gnome/desktop/search-providers" = {
      disable-external = true;
    };
    "org/gnome/desktop/privacy" = {
      recent-files-max-age = -1;
      remember-recent-files = false;
      remember-app-usage = false;
      privacy-screen = true;
    };
    "org/gnome/desktop/wm/preferences" = {
      num-workspaces = builtins.length osConfig.mine.graphics.workspaces;
      workspace-names = osConfig.mine.graphics.workspaces;
      button-layout = "menu,appmenu:minimize,maximize,close";
    };
    "org/gnome/desktop/background" = {
      picture-uri = backgroundPaths.light;
      picture-uri-dark = backgroundPaths.dark;
      show-desktop-icons = true;
    };
    "org/gnome/settings-daemon/plugins/power" = {
      power-button-action = "nothing";
    };
    "org/gnome/settings-daemon/plugins/housekeeping" = {
      donation-reminder-enabled = false;
    };
    "org/gnome/shell/app-switcher" = {
      current-workspace-only = true;
    };
    "org/gnome/desktop/remote-desktop/rdp" = {
      screen-share-mode = "extend";
    };

    # Extensions
    "org/gnome/shell" = {
      disable-extension-version-validation = false;
      disable-user-extensions = false;
      disabled-extensions = [];
      enabled-extensions = map (x: x.extensionUuid) (with pkgs.gnomeExtensions; [
        # Others
        clipboard-indicator
        panel-date-format
        vitals
        dash-to-dock
        customize-clock-on-lock-screen
        appindicator
        smart-home
        tiling-assistant
        # Mine
        pkgs.custom.gnome-legacy-gtk
      ]);
    };

    # Other programs

    "org/gnome/Console" = {
      ignore-scrollback-limit = true;
      theme = "auto";
    };

    "org/gnome/TextEditor" = {
      highlight-current-line = true;
      show-line-numbers = true;
      indent-style = "space";
      tab-width = lib.hm.gvariant.mkUint32 4;
    };

    "org/gnome/evolution/shell" = {
      prefer-symbolic-icons = "yes";
    };

    "nautilus/icon-view" = {
      captions = [ "size" "none" "none" ];
    };

    "de/haeckerfelix/Shortwave" = {
      background-playback = false;
    };

  }

  # Configure the extensions
  (let
    # Path to the extensions
    startPath = "org/gnome/shell/extensions";
    # Build all the items using the previous path
    buildFull = wholeSet:
      builtins.listToAttrs (
        map
        (key: { name = "${startPath}/${key}"; value = builtins.getAttr key wholeSet; })
        (builtins.attrNames wholeSet)
      );
    # The entire configuration

    # Some custom settings
    formatTime = "%H:%M:%S";
    formatDate = "%Y/%m/%d %a %V %Z";
    formatAll = "${formatDate} ${formatTime}";

  in buildFull {

    appindicator = {
      custom-icons =
        map lib.hm.gvariant.mkTuple [
          [ "Teams for Linux_status_icon_1" "teams-for-linux-tray" "teams-tray-activity" ]
          [ "teams-for-linux_status_icon_1" "teams-for-linux-tray" "teams-tray-activity" ]
          [ "Webex" "sparklogosmall" "sparklogosmall" ]
        ];
    };

    clipboard-indicator = {
      display-mode = 0;
      cache-size = 128;
      history-size = 256;
      move-item-first = true;
      disable-down-arrow = false;
      enable-keybindings = false;
    };

    dash-to-dock = {
      apply-custom-theme = true;
      disable-overview-on-startup = true;
      hot-keys = false;
      isolate-monitors = false;
      multi-monitor = false;
      preferred-monitor = -2;
      show-mounts-network = true;
    };

    date-menu-formatter = {
      pattern = "y/MM/dd kk:mm:ss EEE X";
    };

    panel-date-format = {
      format = formatAll;
    };

    customize-clock-on-lockscreen = {
      custom-date-text = formatDate;
      custom-time-text = formatTime;
      custom-style = false;
      remove-hint = true;
      remove-command-output = true;
      remove-date = false;
      remove-time = false;
      command-output-font-color = "";
      hint-font-color = "";
      date-font-color = "";
      time-font-color = "";
    };

    trayIconsReloaded = {
      icons-limit = 5;
      icon-size = 20;
      icon-brightness = 0;
      icon-contrast = 0;
      icon-margin-horizontal = 5;
      icon-padding-horizontal = 20;
      tray-margin-left = 0;
      tray-margin-right = 0;
    };

    vitals = {
      alphabetize = true;
      fixed-widths = true;
      hide-icons = false;
      icon-style = 1;
      hot-sensors = [
        "_processor_usage_"
        "_memory_allocated_"
        "__temperature_max__"
      ];
      position-in-panel = 1;
      show-fan = false;
      show-network = true;
      show-storage = false;
      show-system = false;
      show-temperature = true;
      show-voltage = false;
      use-higher-precision = false;
    };

    mpris-label = {
      auto-switch-to-most-recent = true;
      extension-index = 20;
      extension-place = "center";
      max-string-length = 20;
      left-padding = 0;
      right-padding = 0;
      first-field = "xesam:artist";
      second-field = "";
      right-click-action = "next-track";
      thumb-backward-action = "none";
      thumb-forward-action = "none";
    };

  })

  # Get my custom keybindings
  (let

    # Paths for the configurations
    startMedia = "org/gnome/settings-daemon/plugins/media-keys";
    keybindingsKey = "custom-keybindings";
    keybindingsPath = "${startMedia}/${keybindingsKey}";

    # Launcher
    launcher = "gtk-launch";

    # Super key
    superKey = "<Super>";

    # Custom list of keybindings
    keybindings = (lib.attrsets.concatMapAttrs (name: value: {
      "${pkgs.functions.capitaliseString name}" = let

        # Check what type it is
        binder = if builtins.isAttrs value then
            value.key
          else
            value;

        # Extract from defaults if present
        extracted = if (builtins.hasAttr name defaultApplications) then
            builtins.getAttr name defaultApplications
          else
            name;

        # Build either command or with arguments
        command = if builtins.isAttrs value then
            value.command
          else
            "${launcher} -- ${extracted}";

      in {

        inherit command;
        binding = "${superKey}${pkgs.functions.capitaliseString binder}";

      };
    }) osConfig.mine.graphics.keybindings)
    # Custom keybindings for the browser
    //
    (builtins.listToAttrs (lib.lists.imap0
      (index: eachBrowser:
        lib.attrsets.nameValuePair
          "Browser ${pkgs.functions.capitaliseString eachBrowser.name}"
          {
            command = "${launcher} ${(builtins.elemAt browsersNewInfo index).name}.desktop";
            binding = "${superKey}${pkgs.functions.capitaliseString eachBrowser.key}";
          }
      )
      osConfig.mine.browser.others
    ));

    # Convert custom list into proper dconf
    keybindingsList = let setNow = keybindings; in (map (key:
      { name = key; value = builtins.getAttr key setNow; }
    ) (builtins.attrNames setNow));
    customKeysList = lib.lists.imap0 ( index: item:
      let
        customName = "custom${builtins.toString index}";
      in {
        name = "${keybindingsPath}/${customName}"; value = {
          name = item.name;
          command = item.value.command;
          binding = item.value.binding;
        };
      }
    ) keybindingsList;
    customKeys = builtins.listToAttrs customKeysList;

    # Another entry is needed listing all the created keybindings
    listOfEntryNames = {
      "${startMedia}"."${keybindingsKey}" = map (eachName: "/${eachName}/") (builtins.attrNames customKeys);
    };

    # Join both dconfs into a single one (both the customs and the name list)
    allCustom = customKeys // listOfEntryNames;

  in allCustom)

  # Overwriting keybindings and setting alternatives
  (let

    # Create a list of given size
    genStrRange = size:
      map builtins.toString (lib.lists.range 1 size);

  in {

    "org/gnome/shell/keybindings" = {
        focus-active-notification = [];
        toggle-message-tray = [ "<Super>V" ];
    } //
    # Change all the switch application keybindings
    builtins.listToAttrs (
      map
        (eachIndex:
        { name = "switch-to-application-${eachIndex}"; value = []; })
      (genStrRange (builtins.length osConfig.mine.graphics.workspaces))
    );

    # Media keys reassignment
    "org/gnome/settings-daemon/plugins/media-keys" = {
      help = [];
      magnifier = [ "<Alt><Super>Z" ];
    };

    # Window manager keybindings
    "org/gnome/desktop/wm/keybindings" = {
      close = [ "<Super>BackSpace" "<Alt>F4" ];
      activate-window-menu = [ "<Alt>Space" ];
      # Fix window switching
      switch-applications = [];
      switch-applications-backward = [];
      switch-windows = [ "<Alt>Tab" ];
      switch-windows-backward = [ "<Shift><Alt>Tab" ];
    } //
    # Arrows movement
    {
      # Switch
      switch-to-workspace-left = [ "<Control><Super>Left" ];
      switch-to-workspace-right = [ "<Control><Super>Right" ];
      # Move
      move-to-workspace-left = [ "<Control><Shift><Super>Left" ];
      move-to-workspace-right = [ "<Control><Shift><Super>Right" ];
    } //
    # Workspace specific parts
    builtins.listToAttrs (

      # Switching workspaces
      (map (eachIndex:
        { name = "switch-to-workspace-${eachIndex}"; value = [
          "<Super>${eachIndex}"
        ]; }
      ) (genStrRange (builtins.length osConfig.mine.graphics.workspaces))) ++
      # Moving workspaces
      (map (eachIndex:
        { name = "move-to-workspace-${eachIndex}"; value = [
          "<Super><Shift>${eachIndex}"
        ]; }
      ) (genStrRange (builtins.length osConfig.mine.graphics.workspaces)))
    );

  })];

  # Add some extra env vars
  home.sessionVariables = {
    NIXOS_OZONE_WL = "1";  # Wayland support
    SPICE_NOGRAB = "1";  # No super key grab for spice
    # APPLICATION_UNICODE = "true";  # Enable my own unicode support for the terminal emulators
  };

  # Add theming for qt
  qt = let
    theme = "adwaita";
  in {
    enable = true;
    platformTheme.name = theme;
    style.name = theme;
  };

  # Add my own custom desktop files
  xdg.desktopEntries = customElectron // newBrowsersDesktops;

  # Set my own default applications
  xdg.mimeApps = {
    enable = true;
    defaultApplications = defaultMIMEs;
  };
  # Allow the file to be forced into place
  xdg.configFile."mimeapps.list".force = true;

  # Terminal spacing
  xdg.configFile."gtk-4.0/gtk.css".text = ''
    vte-terminal {
      padding: 2em;
    }
  '';

  # All the browser extensions links
  home.file = listBrowserExtensionFiles;

})
