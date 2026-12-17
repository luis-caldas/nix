{ pkgs, lib, config, ... }:

lib.mkIf config.mine.graphics.enable

{

  # Graphical session and automatic login
  services.displayManager = {
    defaultSession = "gnome";
    # Autologin
    autoLogin = {
      enable = config.mine.graphics.autologin && !config.mine.graphics.rdp;
      user = config.mine.user.name;
    };
  };

  # Desktop manager
  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Fix mutter
  environment.sessionVariables = {
    MUTTER_DEBUG_KMS_THREAD_TYPE = "user";
  };
  systemd.services."getty@tty1".enable = false;
  systemd.services."autovt@tty1".enable = false;

  # Enable plymouth
  boot.plymouth = let
    font = pkgs.reference.more.fonts.file;
  in rec {
    enable = true;
    theme = "main_custom";
    themePackages = let
      # Derive the splash text from the repository owner
      inputText = lib.toUpper (lib.last (lib.splitString "-" pkgs.reference.owner));
    in [ (pkgs.custom.plymouth-mine theme font inputText) ];
    inherit font;
  };

  # Hide boot
  boot.loader = {
    grub = {
      extraConfig = ''
        set timeout_style=hidden
      '';
      splashImage = null;
    };
  };

  # Hide kernel text output
  boot = {
    kernelParams = [ "quiet" "splash" ];
    consoleLogLevel = 0;
  };

  # Set GNOME packages to install
  services.gnome = {
    games.enable = false;
    gnome-keyring.enable = true;
    core-shell.enable = true;
    core-apps.enable = false;
    core-os-services.enable = true;
    core-developer-tools.enable = true;
    # Disable unused network sharing services
    gnome-user-share.enable = false;
    rygel.enable = false;  # DLNA
    # Remote desktop
    gnome-remote-desktop.enable = config.mine.graphics.rdp;
  };
  services.dleyna.enable = false;  # DLNA
  services.geoclue2.enable = false;  # GeoLocation

  # Remote login start automatically
  systemd.services.gnome-remote-desktop = lib.mkIf config.mine.graphics.rdp {
    wantedBy = [ "graphical.target" ];
  };
  # BUG Remove https://github.com/NixOS/nixpkgs/issues/535360
  systemd.services.gnome-remote-desktop-configuration = lib.mkIf config.mine.graphics.rdp {
    path = [ "/run/wrappers" ];
    environment.SHELL = "/run/current-system/sw/bin/bash";
  };

  # Colour calibration
  systemd.services.colord.path = [ pkgs.argyllcms ];
  systemd.tmpfiles.packages = [
    (pkgs.runCommandLocal "argyllcms-links" {} ''
      mkdir -p $out/lib/tmpfiles.d
      find -L ${pkgs.argyllcms}/bin -maxdepth 1 -type f -executable \
        -printf 'L+ /usr/local/bin/%f - - - - %p\n' \
        > $out/lib/tmpfiles.d/argyllcms.conf
    '')
  ];

  # Automatically unlock GNOME keyring
  security.pam.services.gdm.enableGnomeKeyring = true;

  # Hardware graphics acceleration
  hardware.graphics = {
    enable = true;

    # 32-bit compatibility for x86_64 systems
    enable32Bit = pkgs.stdenv.hostPlatform.isx86_64;

    # VA-API and VDPAU interoperability
    extraPackages = lib.optionals (!pkgs.stdenv.hostPlatform.isAarch) (with pkgs; [
      libvdpau-va-gl
      libva-vdpau-driver
    ]);

    # Native 32-bit acceleration libraries
    extraPackages32 = lib.optionals pkgs.stdenv.hostPlatform.isx86_64 (with pkgs.pkgsi686Linux; [
      libva
      libvdpau-va-gl
      libva-vdpau-driver
    ]);
  };

}
