{ lib, pkgs, ... }:
{

  # Configure sudo to work the way I want
  security.sudo = {
    enable = true;
    extraConfig = ''
      %wheel	ALL=(ALL:ALL)	 ALL

      Defaults !mail_always
      Defaults !mail_badpass
      Defaults !mail_no_host
      Defaults !mail_no_perms
      Defaults !mail_no_user
    '';
  };

  # Disable power commands if not super user or on wheel group

  # Legacy blocked
  # (action.id.indexOf("org.freedesktop.consolekit.system.") == 0))
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (
        action.id.indexOf("org.freedesktop.login1.")  == 0 ||
        action.id.indexOf("org.freedesktop.upower.")  == 0 ||
        action.id.indexOf("org.freedesktop.udisks.")  == 0 ||
        action.id.indexOf("org.freedesktop.udisks2.") == 0
      ) {
        if (subject.isInGroup("wheel")) {
          return polkit.Result.YES;
        }
      }
    });
  '';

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
