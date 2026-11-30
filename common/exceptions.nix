{ pkgs, lib, ... }:
{

  # Allow unfree packages
  nixpkgs.config.allowUnfreePackages = with pkgs; map lib.getName [

    ###########
    # General #
    ###########

    # Browser
    chromium chromium.browser widevine-cdm

    # Printing
    brgenml1lpr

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
    jetbrains.pycharm jetbrains.webstorm
    jetbrains.clion jetbrains.datagrip
    jetbrains.idea jetbrains.rust-rover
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

    # Office
    aspellDicts.en-science

    # System
    unrar

  ];

  # !!!!!!!!!!!!!! #
  # Unsafe Section #
  # !!!!!!!!!!!!!! #

  # Allow some insecure packages
  nixpkgs.config.permittedInsecurePackages = with pkgs; map (x: x.name) [

    # For Davinci Resolve
    python2

    # For ESPHome, John & Scapy
    python3Packages.ecdsa

    # JDK & Switch USB Loader
    gradle_7

    # Ventoy
    ventoy

  ];

}