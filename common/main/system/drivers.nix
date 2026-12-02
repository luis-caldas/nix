{ config, lib, ... }:
{

  # Virtual video devices on graphical systems
  boot.extraModulePackages = lib.optional config.mine.graphics.enable
    config.boot.kernelPackages.v4l2loopback;

}