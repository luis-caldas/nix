{ lib, pkgs, config, ... }:
{

  # Make users mutable
  users.mutableUsers = true;

  # Automatic TTY login
  services.getty.autologinUser = lib.mkIf config.mine.user.autologin config.mine.user.name;

  # My user
  users.groups."${config.mine.user.name}".gid = config.mine.user.gid;
  users.users."${config.mine.user.name}" = {

    # Simple user configuration
    isNormalUser = true;
    home = "/home/" + config.mine.user.name;
    description = config.mine.user.desc;

    # Primary group
    group = config.mine.user.name;

    # Supplementary groups based on enabled system features
    extraGroups = [
      "networkmanager"
      "plugdev"
      "dialout"
    ]
      # Administrative access
      ++ lib.optionals config.mine.user.admin [
        "wheel"
        "input" "kvm"
        "disk" "floppy" "optical" "storage"
      ]
      # Hardware access
      ++ lib.optional config.mine.audio "audio"
      ++ lib.optionals config.mine.graphics.enable [ "video" ]
      ++ lib.optionals config.mine.services.printing [ "scanner" "lp" ]
      ++ lib.optional (
        !pkgs.stdenv.hostPlatform.isAarch &&
        !config.mine.minimal
      ) "adbusers"
      # Virtualisation management
      ++ lib.optional (
        config.mine.services.docker.enable &&
        config.mine.services.docker.manager
      ) "docker"
      ++ lib.optional (
        config.mine.services.virtual.enable &&
        config.mine.services.virtual.manager
      ) "libvirtd"
      # Additional system-specific groups
      ++ config.mine.user.groups;

    # Set the custom UID
    uid = config.mine.user.uid;

    # Keys
    openssh.authorizedKeys.keys = pkgs.reference.keys;

  };

  # Management user
  users.users.remote = lib.mkIf (config.mine.services.virtual.enable && config.mine.services.virtual.remote) {
    isNormalUser = true;
    extraGroups = [ "libvirtd" ];
    openssh.authorizedKeys.keys = pkgs.reference.keys;
  };

  # Add custom getty message
  services.getty.greetingLine = config.mine.system.getty.greeting;
  services.getty.helpLine = lib.mkForce ("\n" + config.mine.system.getty.help);

  # Add my custom MOTD
  users.motd = config.mine.system.motd;

}
