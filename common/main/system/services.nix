{ pkgs, lib, config, ... }:
{

  # Open SSH
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = lib.mkForce "no";
      KbdInteractiveAuthentication = false;
      PasswordAuthentication = false;
    };
  };

  # Auto snapshotting
  services.zfs.autoSnapshot.enable = config.mine.services.snapshot;

  # Avahi
  services.avahi = {
    enable = lib.mkOverride 500 config.mine.services.avahi;
    nssmdns4 = lib.mkDefault config.mine.services.avahi;
  };

  # Remote desktop streaming on graphical systems
  services.sunshine = lib.mkIf
    (config.mine.graphics.enable && config.mine.graphics.sunshine) {
      enable = true;
      autoStart = false;
      capSysAdmin = false;  # Might be needed
    };

  # Setup ProxyChains
  programs.proxychains = {
    enable = true;
    localnet = "127.0.0.0/255.0.0.0";
    quietMode = false;
    proxyDNS = true;
    proxies = {
      tor = {
        type = "socks5";
        host = "127.0.0.1";
        port = 9050;
      };
      local = {
        type = "socks5";
        host = "127.0.0.1";
        port = 30085;
      };
    };
  };

  # Virtualisation
  virtualisation.docker.enable = config.mine.services.docker.enable;
  # Set default backend for containers
  virtualisation.oci-containers.backend = "docker";
  # Disable live restore
  virtualisation.docker.liveRestore = false;
  # Networking
  virtualisation.docker.daemon.settings = {
    "default-address-pools" = [{
      base = "172.16.0.0/12";
      size = 24;
    }];
  } // lib.optionalAttrs config.mine.graphics.enable {
    # Publish container ports on loopback unless explicitly requested otherwise
    ip = "127.0.0.1";
    "default-network-opts".bridge."com.docker.network.bridge.host_binding_ipv4" = "127.0.0.1";
  };

  # libvirt configuration
  virtualisation.libvirtd = lib.mkIf config.mine.services.virtual.enable {
    enable = true;
    onBoot = "start";
    onShutdown = "shutdown";
    qemu.runAsRoot = false;
    qemu.swtpm.enable = config.mine.services.virtual.swtpm;
  };

  # Enable VMware if wanted
  virtualisation.vmware.host.enable = config.mine.services.virtual.vmware;
  virtualisation.vmware.guest.enable = config.mine.services.virtual.vmware;
  virtualisation.vmware.guest.headless = !config.mine.graphics.enable;

  # Enable logiops service
  services.logiops.enable = config.mine.graphics.enable;

  # Printing
  services.printing = lib.mkIf config.mine.services.printing {
    enable = true;
    # Disable automatic discovery and sharing
    browsed.enable = false;
    snmpConf = "";
    browsing = false;
    defaultShared = false;
    openFirewall = false;
    # Unix socket only
    listenAddresses = [];
    webInterface = false;
    startWhenNeeded = true;
    clientConf = "ServerName /run/cups/cups.sock";
    allowFrom = [ "localhost" ];
    # Printer drivers
    drivers = with pkgs; [
      # Generic
      gutenprint
      ghostscript
      cups-filters
      foomatic-db-ppds
      # Thermal
      cups-zj-58
      # Canon
      cnijfilter2
      # Brother
      brlaser
    ]
      # Gutenprint binary drivers
      ++ lib.optional stdenv.hostPlatform.isx86_64 gutenprintBin
      # Brother proprietary drivers
      ++ lib.optionals (!stdenv.hostPlatform.isAarch) [
        brgenml1lpr
        brgenml1cupswrapper
      ];
  };

  # Scanning
  hardware.sane = lib.mkIf config.mine.services.printing {
    enable = true;
    extraBackends = with pkgs; [
      sane-airscan
    ];
  };

  # Printer applets
  programs.system-config-printer.enable =
    config.mine.graphics.enable && config.mine.services.printing;

  # Keep sshd installed but do not auto start
  systemd.services.sshd = lib.mkIf (!config.mine.services.ssh) {
    wantedBy = lib.mkForce [];
    restartTriggers = lib.mkForce [];
  };

  # fwupd
  services.fwupd.enable = config.mine.services.fwupd;

  # Add gotop if wanted
  systemd.services.gotopper = lib.mkIf config.mine.boot.top {
    after = [ "getty.target" ];
    description = "Show systems resources instead of terminal";
    serviceConfig = {
      ExecStart = [ "${pkgs.gotop}/bin/gotop" ];
      Type = "idle";
      Restart = "always";
      RestartSec = "0";
      StandardInput = "tty";
      StandardOutput = "tty";
      TTYPath = "/dev/tty7";
      TTYReset = "yes";
      TTYVHangup = "yes";
      TTYVTDisallocate = "yes";
      IgnoreSIGPIPE = "no";
      SendSIGHUP = "yes";
      ExecStartPost = "${pkgs.kbd}/bin/chvt 7";
    };
    wantedBy = [ "multi-user.target" ];
  };

}
