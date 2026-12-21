{ pkgs, ... }:
{

  # Simple packages to get any user going
  environment.systemPackages = with pkgs; [

    # Default
    util-linux

    # File
    tree
    file

    # Encoding
    dos2unix

    # Compression
    pigz
    unar
    zip
    p7zip
    lz4

    # Encryption
    gnupg
    openssl
    cryptsetup
    wireguard-tools

    # Password
    pwgen
    mkpasswd

    # Boot
    sbctl
    grub2
    grub2_efi
    efibootmgr

    # Disks
    hdparm
    hddtemp
    gptfdisk
    nvme-cli
    smartmontools

    # Partitioning
    parted

    # iOS
    ifuse
    libheif
    libheif.out

    # Versioning
    git

    # Diff
    delta

    # Release
    lsb-release

    # Data
    pv
    ripgrep

    # Printing
    ccze

    # Text
    less
    most
    unixtools.xxd

    # Editor
    hexedit

    # Monitor
    htop
    gotop

    # GPU monitoring
    radeontop

    # OpenCL
    clinfo

    # Monitoring
    lsof
    psmisc
    sysstat
    witr

    # Stress
    stress
    evtest

    # Muxer
    screen

    # Shell
    bc

    # JSON
    jq
    jless

    # Nix
    nix-du
    nix-top
    nix-tree
    nix-diff

    # XDG
    trash-cli
    xdg-user-dirs

    # Download
    wget

    # Networking
    dig
    ntp
    ldns
    nmap
    hping
    socat
    tcpdump
    tcping-go
    net-tools

    # Interfaces
    bridge-utils

    # Network speed
    iperf

    # Network tools
    iw
    ethtool
    iproute2
    shadowsocks-rust

    # Utils
    killall
    binutils
    moreutils
    v4l-utils
    inotify-tools

    # Compatibility
    envsubst

    # System monitoring
    lshw
    usbutils
    pciutils
    dmidecode

    # Sensors
    lm_sensors

    # Serial
    picocom
    minicom

  ];

}
