{ pkgs, lib, config, ... }: let

  ##############
  # Networking #
  ##############

  net = rec {

    aether = {

      # Networks
      count = 3;

      # Numbering
      table = 100;   # Routing table base
      zone = 10000;  # Conntrack zone base
      offset = 5;    # Generated bridge numbering offset

    };

    # Physical
    one = "enp5s0"; # 1GbE
    ten = {
      outside = "enp6s0f0np0"; # 10GbE Outside facing
      inside = "enp6s0f1np1";  # 10GbE Inside facing
    };

    # Virtual
    bridges = lib.genAttrs [
      "pool"  # Connects stan to each isolated ISP facing veth pair
      "stub"  # Bridge containing the physical outside NIC
      "ice"   # Bridge containing the physical inside NIC
      "fire"  # Host bridge on service
      #
      "gate"  # Bridge between a client and its host side gateway
    ] lib.id;

    # Routing
    routes = lib.genAttrs [
      "lane"  # One VRF per WAN
      "cord"  # Isolated veth port
      "line"  # Peer of cord, runs the DHCP client inside lane
    ] lib.id;

    # VLANs
    vlans = {
      stan = {
        name = "stan"; # ISP specific VLAN on outside facing, attached to pool
        id = 10;
      };
      service = {
        name = "service"; # Services VLAN on ice, attached to fire.
        id = 20;
      };
    };

    # IPs configuration
    inter = {
      start = "100.100";
      mask = "30";
      host = "2";   # Gateway (us)
      client = "1"; # Client
    };

    # Settings
    settings = rec {

      vrf = [
        routes.lane
        routes.line
        #
        bridges.gate
      ];

      dhcp = [
        routes.lane
        routes.line
      ];

      isolated = [
        ten.outside
        #
        bridges.stub
        bridges.pool
        #
        vlans.stan.name
        #
        routes.cord
      ]
      ++ vrf;

      virtual = [
        bridges.ice
        bridges.gate
      ];

      host = [
        one
        bridges.fire
      ];

    };

  };

  # Helper
  vrfNetworks = builtins.genList (iteration: let
    # String number
    number = toString iteration;
    # Start of network
    subnet = "${net.inter.start}.${number}";
  in {

    # Numbering
    inherit iteration;

    # Naming
    gate = "${net.bridges.gate}${number}";
    lane = "${net.routes.lane}${number}";
    cord = "${net.routes.cord}${number}";
    line = "${net.routes.line}${number}";

    # Tables
    table = net.aether.table + iteration;
    zone = net.aether.zone + iteration;

    # IPs
    gateway = "${subnet}.${net.inter.host}/${net.inter.mask}";
    client = "${subnet}.${net.inter.client}";

  }) net.aether.count;

  ##############
  # Containers #
  ##############

  shared = {

    # Configure all the needed networks
    networks = pkgs.functions.container.createNames (let
      default = "default";
    in {
      simplifierIn = default;
      dataIn = {
        # Defaults
        "${default}" = [
          # Front
          "front"  # Only for proxy use
          # Asterisk
          "asterisk"
        ];
      };
    });

    # Configure the needed names
    names =  pkgs.functions.container.createNames { dataIn = {
      # Non split containers
      app = [
        # Front
        "front"
      ];
      # Asterisk
      asterisk = {
        app = [ "app" ];
        web = [ "simple" "normal" ];
      };
    };};

  };

  # Build projects
  builtProjects = pkgs.functions.container.projects ./containers shared;

in {

  ########
  # Boot #
  ########

  # Startup modules
  boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod" "vfio-pci" ];
  boot.kernelParams = [ "pcie_aspm=off" "amd_iommu=on" "iommu=pt" "pci=noaer" ];
  boot.kernelModules = [ "kvm-amd" "vrf" "br_netfilter" ];

  # Encryption
  boot.zfs.requestEncryptionCredentials = true;

  # Swappiness
  boot.kernel.sysctl."vm.swappiness" = 1;

  #######
  # Own #
  #######

  # My own configuration
  mine = {
    minimal = true;
    services = {
      ssh = true;
      snapshot = true;
      docker.enable = true;
      virtual.enable = true;
      virtual.remote = true;
    };
  };

  ######################
  # === Networking === #
  ######################

  # Forwarding
  boot.kernel.sysctl = {

    # Forwarding
    "net.ipv4.ip_forward" = 1;

    # Keep unbound host sockets out of the routing domains
    "net.ipv4.tcp_l3mdev_accept" = 0;
    "net.ipv4.udp_l3mdev_accept" = 0;
    "net.ipv4.raw_l3mdev_accept" = 0;

    # Disable RP
    "net.ipv4.conf.all.rp_filter" = 0;
    "net.ipv4.conf.default.rp_filter" = 0;

    # ARP exposure
    "net.ipv4.conf.all.arp_ignore" = 1;
    "net.ipv4.conf.all.arp_announce" = 2;

    # Keep switched frames out of the IP and ARP firewall hooks
    "net.bridge.bridge-nf-call-arptables" = 0;
    "net.bridge.bridge-nf-call-iptables" = 0;
    "net.bridge.bridge-nf-call-ip6tables" = 0;
    "net.bridge.bridge-nf-filter-vlan-tagged" = 0;

    # Disable IPv6 globally
    "net.ipv6.conf.all.disable_ipv6" = 1;
    "net.ipv6.conf.default.disable_ipv6" = 1;

  };

  ### # Config Layout # ###

  # 0X - Virtual Devices - Bridges
  # 1X - Virtual Devices - VLANs
  # 3X - Virtual Devices - VRFs
  # 4X - Virtual Devices - VEths

  # 5X - Networks - Real Devices

  # 6X - Networks - Bridges
  # 7X - Networks - VLANs
  # 8X - Networks - VRFs
  # 9X - Networks - VEths

  # Main settings
  systemd.network = lib.mkMerge ([

    {

      # Enable
      enable = true;

      ########
      # Stub #
      ########

      # Bridge
      netdevs."00-${net.bridges.stub}" = {
        netdevConfig.Kind = "bridge";
        netdevConfig.Name = net.bridges.stub;
      };
      networks."60-${net.bridges.stub}" = {
        matchConfig.Name = net.bridges.stub;
        networkConfig.LinkLocalAddressing = "no";
        linkConfig.RequiredForOnline = "carrier";
      };

      # VLAN
      netdevs."10-${net.vlans.stan.name}" = {
        netdevConfig.Kind = "vlan";
        netdevConfig.Name = net.vlans.stan.name;
        vlanConfig.Id = net.vlans.stan.id;
      };
      networks."70-${net.vlans.stan.name}" = {
        matchConfig.Name = net.vlans.stan.name;
        networkConfig.Bridge = net.bridges.pool;
        networkConfig.LinkLocalAddressing = "no";
        linkConfig.RequiredForOnline = "enslaved";
      };

      # Physical
      networks."50-wan" = {
        matchConfig.Name = net.ten.outside;
        networkConfig.Bridge = net.bridges.stub;
        networkConfig.VLAN = net.vlans.stan.name;
        networkConfig.LinkLocalAddressing = "no";
        linkConfig.RequiredForOnline = "enslaved";
      };

      ########
      # Pool #
      ########

      # Bridge
      netdevs."01-${net.bridges.pool}" = {
        netdevConfig.Kind = "bridge";
        netdevConfig.Name = net.bridges.pool;
      };
      networks."61-${net.bridges.pool}" = {
        matchConfig.Name = net.bridges.pool;
        networkConfig.LinkLocalAddressing = "no";
        linkConfig.RequiredForOnline = "carrier";
      };

      #######
      # Ice #
      #######

      # Bridge
      netdevs."02-${net.bridges.ice}" = {
        netdevConfig.Kind = "bridge";
        netdevConfig.Name = net.bridges.ice;
      };
      networks."62-${net.bridges.ice}" = {
        matchConfig.Name = net.bridges.ice;
        # networkConfig.DHCP = "ipv4";
        # dhcpV4Config.RouteMetric = 8192;
        networkConfig.VLAN = net.vlans.service.name;
        networkConfig.LinkLocalAddressing = "no";
        linkConfig.RequiredForOnline = "carrier";
      };

      # Physical
      networks."51-lan" = {
        matchConfig.Name = net.ten.inside;
        networkConfig.Bridge = net.bridges.ice;
        linkConfig.RequiredForOnline = "enslaved";
      };

      # VLAN
      netdevs."11-${net.vlans.service.name}" = {
        netdevConfig.Kind = "vlan";
        netdevConfig.Name = net.vlans.service.name;
        vlanConfig.Id = net.vlans.service.id;
      };
      networks."71-${net.vlans.service.name}" = {
        matchConfig.Name = net.vlans.service.name;
        networkConfig.Bridge = net.bridges.fire;
        networkConfig.LinkLocalAddressing = "no";
        linkConfig.RequiredForOnline = "enslaved";
      };

      ########
      # Fire #
      ########

      # Bridge
      netdevs."03-${net.bridges.fire}" = {
        netdevConfig.Kind = "bridge";
        netdevConfig.Name = net.bridges.fire;
      };
      networks."63-${net.bridges.fire}" = {
        matchConfig.Name = net.bridges.fire;
        networkConfig.DHCP = "ipv4";
        networkConfig.LinkLocalAddressing = "no";
        linkConfig.RequiredForOnline = "carrier";
      };

      #########
      # Maint #
      #########

      # Physical
      networks."52-maint" = {
        matchConfig.Name = net.one;
        networkConfig.DHCP = "ipv4";
        networkConfig.LinkLocalAddressing = "no";
        dhcpV4Config.RouteMetric = 16384;
        linkConfig.RequiredForOnline = "no";
      };

    }

  ] ++

  (map (n: let

    # Add current iteration number to a base
    numberer = { base, skip ? false }: let
      current = n.iteration + (if skip then net.aether.offset else 0);
    in
      assert base < 10;
      assert current < 10;
      lib.strings.fixedWidthNumber 2 ((base * 10) + current);

  in {

    ########
    # VRFs #
    ########

    netdevs."${numberer {base = 3;}}-${n.lane}" = {
      netdevConfig.Kind = "vrf";
      netdevConfig.Name = n.lane;
      vrfConfig.Table = n.table;
    };

    networks."${numberer {base = 8;}}-${n.lane}" = {
      matchConfig.Name = n.lane;
      networkConfig.LinkLocalAddressing = "no";
      networkConfig.ConfigureWithoutCarrier = true;
      linkConfig.RequiredForOnline = "carrier";
      # The high metric default keeps lookups inside this VRF during lease loss
      routes = [
        {
          Destination = "0.0.0.0/0";
          Type = "unreachable";
          Table = n.table;
          Metric = 4278198272;
        }
      ];
    };

    ##############
    # Out Bridge #
    ##############

    netdevs."${numberer {base = 0; skip = true;}}-${n.gate}" = {
      netdevConfig.Kind = "bridge";
      netdevConfig.Name = n.gate;
    };

    networks."${numberer {base = 6; skip = true;}}-${n.gate}" = {
      matchConfig.Name = n.gate;
      networkConfig.VRF = n.lane;
      networkConfig.Address = n.gateway;
      networkConfig.LinkLocalAddressing = "no";
      # Configure before client tap
      networkConfig.ConfigureWithoutCarrier = true;
      # Exclude this from the online check
      linkConfig.RequiredForOnline = "no";
    };

    ####################
    # Virtual Ethernet #
    ####################

    netdevs."${numberer {base = 4;}}-${n.cord}" = {
      netdevConfig.Kind = "veth";
      netdevConfig.Name = n.cord;
      peerConfig.Name = n.line;
    };

    networks."${numberer {base = 9;}}-${n.cord}" = {
      matchConfig.Name = n.cord;
      networkConfig.Bridge = net.bridges.pool;
      networkConfig.LinkLocalAddressing = "no";
      # Isolated bridge ports can reach non isolated ports only
      bridgeConfig.Isolated = true;
      linkConfig.RequiredForOnline = "enslaved";
    };

    networks."${numberer {base = 9;}}-${n.line}" = {
      matchConfig.Name = n.line;
      networkConfig.VRF = n.lane;
      networkConfig.DHCP = "ipv4";
      networkConfig.LinkLocalAddressing = "no";
      dhcpV4Config = {
        ClientIdentifier = "mac";
        Hostname = pkgs.networks.hostname;  # If required in the future
        SendHostname = false;
        UseHostname = false;
        RapidCommit = false;
        UseMTU = true;
        UseRoutes = true;
        UseGateway = true;
        RouteTable = n.table;
        RouteMetric = 1024;
        MaxAttempts = "infinity";
        UseDNS = false;
        UseDomains = false;
        UseNTP = false;
      };
      # MAC spoofing
      linkConfig.MACAddress =
        pkgs.functions.spoofMAC config.mine.system.hostname n.iteration pkgs.networks.mac.spoof;
      linkConfig.RequiredForOnline = "routable";
    };

  }) vrfNetworks));

  ####################
  # NAT & Forwarding #
  ####################

  networking = let

    # Resolve interface names
    devices = n: map (name: n.${name} or name);
    vrfDevices = n: devices n net.settings.vrf;

    # Helpers for interfaces
    dhcpInterfaces = lib.unique (lib.concatMap (n: devices n net.settings.dhcp) vrfNetworks);
    routedInterfaces = lib.concatMap vrfDevices vrfNetworks;
    isolatedInterfaces = lib.unique (lib.concatMap (n: devices n net.settings.isolated) vrfNetworks);

    # Helpers for rules
    generateRules = rule: lib.concatMapStringsSep "\n" rule vrfNetworks;
    dhcpInputRules = generateRules (n: ''
      iifname "${n.lane}" meta sdifname "${n.line}" udp sport 67 udp dport 68 counter accept
    '');
    forwardingRules = generateRules (n: ''
      iifname "${n.lane}" meta sdifname "${n.gate}" oifname "${n.line}" counter accept
      iifname "${n.lane}" meta sdifname "${n.line}" oifname "${n.gate}" counter accept
    '');
    hostRules = lib.concatMapStringsSep "\n" (src:
      lib.concatMapStringsSep "\n" (dst:
        ''iifname "${src}" oifname "${dst}" counter drop''
      ) (lib.remove src net.settings.host)
    ) net.settings.host;

  in {

    # Only the explicit set request leases
    useDHCP = lib.mkForce false;
    networkmanager.enable = lib.mkForce false;

    nftables = {
      enable = true;
      flushRuleset = false;
      checkRuleset = true;
      tables.natter = {

        # Family
        family = "ip";

        #########
        # Rules #
        #########

        content = let

          # Create set
          interfaceSet = names:
            "{ " + lib.concatMapStringsSep ", " builtins.toJSON names + " }";

        in ''

          # Isolated networks
          set isolated {
            type ifname;
            elements = ${interfaceSet isolatedInterfaces};
          }

          # DHCP
          set dhcp {
            type ifname;
            elements = ${interfaceSet dhcpInterfaces};
          }

          # Assign the same conntrack zone to both sides of each WAN before tracking
          chain zone_prerouting {

            type filter hook prerouting priority raw; policy accept;

            ${generateRules (n: ''
              # Prevent client source address spoofing
              iifname "${n.gate}" ip saddr != ${n.client} counter drop
              iifname ${interfaceSet (vrfDevices n)} ct zone set ${toString n.zone}
            '')}

          }

          chain zone_output {
            type filter hook output priority raw; policy accept;

            ${generateRules (n: ''
              oifname ${interfaceSet (vrfDevices n)} ct zone set ${toString n.zone}
            '')}
          }

          # Host delivery
          chain input {
            type filter hook input priority -10; policy accept;

            ${dhcpInputRules}

            iifname @isolated counter drop
            meta sdifname @isolated counter drop
          }

          chain output {
            type filter hook output priority -10; policy accept;

            oifname @dhcp udp sport 68 udp dport 67 counter accept
            oifname ${interfaceSet routedInterfaces} icmp type { destination-unreachable, time-exceeded, parameter-problem } counter accept
            oifname @isolated counter drop
          }

          # Match the VRF
          chain forward {
            type filter hook forward priority -10; policy accept;

            ${hostRules}
            ${forwardingRules}

            iifname @isolated counter drop
            meta sdifname @isolated counter drop
            oifname @isolated counter drop
          }

          # First pass through prerouting sees the real uplink
          chain prerouting {
            type nat hook prerouting priority dstnat - 1; policy accept;

            ${generateRules (n: ''
              iifname "${n.line}" udp sport 67 udp dport 68 counter return
              iifname "${n.line}" fib daddr . iif type local counter dnat to ${n.client}
            '')}
          }

          chain postrouting {
            type nat hook postrouting priority srcnat - 1; policy accept;

            ${generateRules (n: ''
              oifname "${n.line}" ip saddr ${n.client} counter masquerade
            '')}
          }
        '';
      };
    };

    ### # ! Firewall needs to be disabled ! # ###
    firewall.enable = lib.mkForce false;

  };

  ##################
  # Virtualisation #
  ##################

  # Arion
  virtualisation.arion.projects = builtProjects;

  # Services
  systemd.services = let
    # Build names
    bridges = lib.unique (lib.concatMap (n:
      map (name: n.${name} or name) net.settings.virtual
    ) vrfNetworks);
    # Devices naming
    devices = map (name: "sys-subsystem-net-devices-${name}.device") bridges;
  in lib.mkMerge [
    # Containers
    (pkgs.functions.container.createDependencies builtProjects)
    # VM dependencies
    {
      libvirtd = {
        after = devices;
        requires = devices;
      };
    }
  ];

  #######
  # UPS #
  #######

  # UPS configuration
  power.ups = {

    # Enable
    enable = true;
    mode = "netserver";

    # Device
    ups.apc = {
      port = "auto";
      driver = "usbhid-ups";
      description = "APC Smart 2200VA UPS";
      directives = lib.mapAttrsToList (name: value: "${name} = \"${value}\"") {
        vendorid = "051D";
        productid = "0002";
      };
    };

    # Service
    upsd = {
      enable = true;
      # Bind address
      listen = [ { address = "0.0.0.0"; } ];
    };

    # Users
    users.admin = {
      # UPS Monitor
      upsmon = "primary";
      # Password
      passwordFile = "/data/local/nut/pass";
    };

    # Maintenance
    users.maintenance = {
      instcmds = [ "ALL" ];
      actions = [ "set" "fsd" ];
      # Password
      passwordFile = "/data/local/nut/maintenance_pass";
    };
    # Monitor
    upsmon = {

      # Connection
      monitor.main = {
        system = "apc@localhost";
        powerValue = 1;
        user = "admin";
        passwordFile = "/data/local/nut/pass";
        type = "primary";
      };

      # Settings
      settings = pkgs.functions.ups.sharedConf // {

        # Scheduling Script
        NOTIFYCMD = "${pkgs.functions.ups.serverScript}";

        # Notify
        NOTIFYFLAG = pkgs.functions.ups.mapNotifyFlags [
          "ONLINE"   "ONBATT"  "LOWBATT"  "FSD"
          "COMMOK"   "COMMBAD" "SHUTDOWN"
          "REPLBATT" "NOCOMM"  "NOPARENT"
        ] pkgs.functions.ups.defaultNotify;

      };

    };

  };

  #########
  # Email #
  #########

  # Configure the email sender
  programs.msmtp = {
    enable = true;
    setSendmail = true;
    defaults = {
      aliases = "/data/local/mail/alias";
      port = 465;
      tls_trust_file = "/etc/ssl/certs/ca-certificates.crt";
      tls = "on";
      auth = "login";
      tls_starttls = "off";
    };
    accounts = let
      mailDomain = lib.strings.fileContents /data/local/mail/domain;
      accountMail = lib.strings.fileContents /data/local/mail/account;
    in {
      default = {
        host = mailDomain;
        passwordeval = "${pkgs.coreutils}/bin/cat /data/local/mail/password";
        user = accountMail;
        from = accountMail;
      };
    };
  };

  ################
  # File Systems #
  ################

  # Boot

  fileSystems."/boot" =
    { device = "/dev/disk/by-uuid/B7F0-3A34";
      fsType = "vfat";
    };

  # System

  fileSystems."/" =
    { device = "vimmer/safe/system/root";
      fsType = "zfs";
    };

  fileSystems."/home" =
    { device = "vimmer/safe/system/home";
      fsType = "zfs";
    };

  fileSystems."/data/vm" =
    { device = "vimmer/safe/system/vm";
      fsType = "zfs";
    };

  fileSystems."/nix" =
    { device = "vimmer/safe/system/nix";
      fsType = "zfs";
    };

  fileSystems."/tmp" =
    { device = "vimmer/safe/system/tmp";
      fsType = "zfs";
    };

  # Data

  fileSystems."/data/local" =
    { device = "vimmer/safe/data";
      fsType = "zfs";
    };

  # SWAP

  swapDevices = [{
    device = "/dev/disk/by-partuuid/63383757-a754-4c79-9754-5d4d8feab235";
    randomEncryption.enable = true;
  }];

  powerManagement.cpuFreqGovernor = lib.mkDefault "powersave";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  system.stateVersion = "23.05";

}
