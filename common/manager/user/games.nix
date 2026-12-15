{ pkgs, lib, osConfig, ... }:

lib.mkIf osConfig.mine.games

{

  # Games
  home.packages = with pkgs; [
    #
  ] ++
  lib.optionals (!pkgs.stdenv.hostPlatform.isAarch) [

    # BUG Broken
    # Dwarf Fortress
    # (pkgs.dwarf-fortress-packages.dwarf-fortress-full.override {
    #   theme = null;
    #   enableIntro = false;
    #   enableFPS = true;
    #   enableDFHack = false;
    #   enableStoneSense = false;
    #   enableTWBT = false;
    #   enableTextMode = true;
    # })

  ];

}
