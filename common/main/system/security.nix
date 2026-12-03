{ lib, pkgs, ... }:
{

  # Configure sudo to work the way I want
  security.sudo = {
    enable = false;
    wheelNeedsPassword = true;
    extraConfig = ''
      Defaults !mail_always
      Defaults !mail_badpass
      Defaults !mail_no_host
      Defaults !mail_no_perms
      Defaults !mail_no_user
    '';
  };

  boot.kernel.sysctl = {
    # Restrict kernel information disclosure
    "kernel.kptr_restrict" = 2;
    "kernel.dmesg_restrict" = 1;
    # Restrict process inspection
    "kernel.yama.ptrace_scope" = 1;
    # Restrict filesystem-based privilege escalation
    "fs.protected_symlinks" = 1;
    "fs.protected_hardlinks" = 1;
    "fs.protected_fifos" = 2;
    "fs.protected_regular" = 2;
    # Disable setuid application core dumps
    "fs.suid_dumpable" = 0;
  };

  # Disable power commands if not super user or on wheel group

  # Legacy blocked
  # (action.id.indexOf("org.freedesktop.consolekit.system.") == 0))
  # security.polkit.extraConfig = ''
  #   polkit.addRule(function(action, subject) {
  #     if (
  #       action.id.indexOf("org.freedesktop.login1.")  == 0 ||
  #       action.id.indexOf("org.freedesktop.upower.")  == 0 ||
  #       action.id.indexOf("org.freedesktop.udisks.")  == 0 ||
  #       action.id.indexOf("org.freedesktop.udisks2.") == 0
  #     ) {
  #       if (subject.isInGroup("wheel")) {
  #         return polkit.Result.YES;
  #       }
  #     }
  #   });
  # '';

  # Configure the SSH client
  programs.ssh = {
    # Disable askpass graphical password program
    askPassword = "";
  };

  # Disable Gnome Agent
  services.gnome.gcr-ssh-agent.enable = lib.mkForce false;

  # Add my custom certificate authorities
  security.pki.certificateFiles = builtins.filter
    (file: lib.hasSuffix ".pem" (builtins.toString file))
    (lib.filesystem.listFilesRecursive "${pkgs.reference.projects.pub}/ssl");

  # Also set the paths for all the certificates so they stick
  environment.sessionVariables = {
    SSL_CERT_FILE = "/etc/ssl/certs/ca-bundle.crt";
  };

}
