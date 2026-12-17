{ lib, config, pkgs, ... }:
{

  boot.blacklistedKernelModules = [
    # For NFC
    "pn533"
    "pn533_usb"
    "nfc"
  ];

  # The uaccess tags do not work above priority 73, these extra rules are 99
  services.udev.extraRules = ''

    # VFIO
    SUBSYSTEM=="vfio", MODE="0660", GROUP="kvm"

    # USB Serial UPS
    SUBSYSTEM=="tty", ATTRS{idVendor}=="10c4", ATTRS{idProduct}=="ea60", OWNER="root", MODE="0600", SYMLINK+="ttyUPS"

    # Temperature Sensor
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="e025", MODE="0660", GROUP="plugdev"

    # Serial USB Specific Recovery
    SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", SYMLINK+="ttyRECOVER", GROUP="plugdev", MODE="0660"

    # STM32 DFU Bootloader
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", GROUP="plugdev", MODE="0660"

    # XGecu Programmer
    SUBSYSTEM=="usb", ATTRS{idVendor}=="a466", ATTRS{idProduct}=="0a53", GROUP="plugdev", MODE="0660"

    # Betaflight
    SUBSYSTEM=="tty", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="5740", ATTRS{manufacturer}=="Betaflight", GROUP="plugdev", MODE="0660"

    # Bandit
    SUBSYSTEM=="usb|tty", ATTRS{idVendor}=="10c4", ATTRS{idProduct}=="ea60", GROUP="plugdev", MODE="0660"

    # Boxer
    SUBSYSTEM=="usb|tty", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="5740", ATTRS{product}=="*Boxer*", GROUP="plugdev", MODE="0660"

    # Chameleon
    SUBSYSTEM=="tty", ATTRS{idVendor}=="1915", ATTRS{idProduct}=="521f", GROUP="plugdev", MODE="0660"
    SUBSYSTEM=="tty", ATTRS{idVendor}=="1915", ATTRS{idProduct}=="521a", GROUP="plugdev", MODE="0660"

    # Hantek DSO-6022BL
    SUBSYSTEM=="usb", ACTION=="add", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="04b4", ATTRS{idProduct}=="602a", GROUP="plugdev", MODE="0660"
    SUBSYSTEM=="usb", ACTION=="add", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="04b5", ATTRS{idProduct}=="602a", GROUP="plugdev", MODE="0660"
    SUBSYSTEM=="usb", ACTION=="add", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="0925", ATTRS{idProduct}=="3881", GROUP="plugdev", MODE="0660"

    # Keychron
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3434", GROUP="plugdev", MODE="0660"

    # Nintendo
    SUBSYSTEM=="usb", ATTRS{idVendor}=="057e", ATTRS{idProduct}=="3000", GROUP="plugdev", MODE="0660"
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0955", ATTRS{idProduct}=="7321", GROUP="plugdev", MODE="0660"

  '';

  services.udev.extraHwdb = ''
    evdev:input:*v4842p0001*
      KEYBOARD_KEY_c0041=enter
      KEYBOARD_KEY_c00cf=search
  '';

  hardware.rtl-sdr.enable = lib.mkDefault (!config.mine.minimal);
  hardware.hackrf.enable = lib.mkDefault (!config.mine.minimal);

  hardware.enableRedistributableFirmware = true;

}
