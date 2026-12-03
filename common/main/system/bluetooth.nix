{ lib, config, ... }:

lib.mkIf config.mine.bluetooth

{

  # Allow Bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true; # Battery level
        FastConnectable = true;
        DiscoverableTimeout = 60;  # Seconds
        PairableTimeout = 60;  # Seconds
      };
      Policy = {
        AutoEnable = true;
      };
    };
  };

}
