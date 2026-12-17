{ pkgs, lib, ... }:
{

  # Allow unfree packages
  nixpkgs.config.allowUnfreePackages = [

    # Roms
    "baserom.us.z64"

  ] ++ (with pkgs; map lib.getName [

    ###########
    # General #
    ###########

    # Browser
    chromium chromium.browser widevine-cdm

    # Printing
    brgenml1lpr cnijfilter2

    # Intel
    intel-ocl

    # Memtest
    memtest86-efi

    # Display
    displaylink
    linuxPackages.nvidia_x11
    linuxPackages.nvidia_x11.settings

    # Ventoy
    ventoy

    ################
    # Home Manager #
    ################

    # Games
    assaultcube space-cadet-pinball
    steam steam-unwrapped steam-run
    dwarf-fortress
    clonehero
    shipwright _2ship2harkinian
    sm64ex sm64coopdx
    libretro.snes9x

    # Production
    davinci-resolve
    reaper linuxsampler

    # Music
    spotify

    # Social
    discord

    # Android
    androidenv.androidPkgs.tools

    # Software Development
    pycharm webstorm clion datagrip rust-rover intellij-idea
    winbox
    volatility3
    drawio

    # Work
    zoom
    webex
    omnissa-horizon-client
    vmware-workstation

    # Fonts
    corefonts vista-fonts helvetica-neue-lt-std

    # System
    unrar

  ]);

  #############
  # Overrides #
  #############

  nixpkgs.overlays = let

    overrides = final: prev: {

      # Courier
      courier-prime = import pkgs.reference.projects.fonts { pkgs = prev; };

      # Omnissa
      omnissa-horizon-client = prev.omnissa-horizon-client.override {
        buildFHSEnv = args: prev.buildFHSEnv (args // {
          profile = (args.profile or "") + ''
            export TMPDIR=/tmp
          '';
          targetPkgs = pkgs: map (pkg:
            if prev.lib.getName pkg == "omnissa-horizon-files"
            then pkg.overrideAttrs (old: {
              postFixup = (old.postFixup or "") + ''
                export LC_ALL=C

                pattern='^%s/omnissa-%s(/%s|/mmr/omnissa-mmr-%d\.config|/%s/omnissa-%s-%d\.config)?$'
                patched=0

                while IFS= read -r -d "" file; do
                  [[ "$(head -c 4 "$file")" == $'\x7fELF' ]] || continue
                  grep -azEq "$pattern" "$file" || continue

                  size=$(stat -c %s "$file")

                  sed -zEi "s#$pattern#%s/.cache/o%s\1#" "$file"

                  [[ "$(stat -c %s "$file")" == "$size" ]] || exit 1
                  grep -azEq "$pattern" "$file" && exit 1

                  patched=$((patched + 1))
                done < <(find "$out/lib" -type f -name '*.so*' -print0)

                (( patched >= 4 )) || exit 1
              '';
            })
            else pkg
          ) (args.targetPkgs pkgs);
        });
        makeDesktopItem = args: prev.makeDesktopItem (args // {
          icon = "pcloud";
        });
      };

      # WebEx
      webex = prev.webex.overrideAttrs (old: {
        postFixup = (old.postFixup or "") + ''
          sed -i 's|^Icon=.*|Icon=sparklogosmall|' \
            "$out/share/applications/webex.desktop"
        '';
      });

      # BUG Remove
      colord = prev.colord.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace src/sensors/argyll/{cd-spawn.c,cd-sensor-argyll.c} \
            --replace-fail SIGQUIT SIGTERM \
            --replace-fail sigquit sigterm

          substituteInPlace src/sensors/argyll/cd-spawn.h \
            --replace-fail SIGQUIT SIGTERM
        '';
      });

      # BUG Remove
      gnomeExtensions = prev.gnomeExtensions // {
        appindicator = prev.gnomeExtensions.appindicator.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace appIndicator.js \
              --replace-fail \
                'const commonArgs = [theme, iconType, iconSize];' \
                'const commonArgs = [this._customIcons.size ? null : theme, iconType, iconSize];'
          '';
        });
      };

      # BUG Remove
      # Nextcloud
      nextcloud-client = prev.nextcloud-client.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          sed -i '1i#include <QFileInfo>' src/gui/tray/asyncimageresponse.cpp
        '';
      });

    };

  in lib.mkAfter [
    (final: prev: (overrides final prev) // {
      # Mirror the package overrides to unstable
      unstable = prev.unstable.extend overrides;
    })
  ];


  # !!!!!!!!!!!!!! #
  # Unsafe Section #
  # !!!!!!!!!!!!!! #

  # Allow some insecure packages
  nixpkgs.config.permittedInsecurePackages = with pkgs; map (x: x.name) [

    # For ESPHome, John & Scapy
    python3Packages.ecdsa

    # Ventoy
    ventoy

  ];

}