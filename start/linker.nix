{ lib, config, pkgs, ... }:
let

  # Extract this version from Nixpkgs
  version = lib.versions.majorMinor lib.version;

  # Home Manager
  homeManager = builtins.fetchTarball {
    url = "https://github.com/nix-community/home-manager/archive/release-${version}.tar.gz";
  };

  # Lanzaboote
  lanzaboote = let
    version = "1.0.0";
  in import (builtins.fetchTarball ({
    url = "https://github.com/nix-community/lanzaboote/archive/v${version}.tar.gz";
    sha256 = "sha256:17srvx92f0xymayfislm5d87bjd6n1p80s350my8si737iaa16a4";
  })) { inherit pkgs; };

  # Recursively discover Nix modules
  listModules = directory:
    lib.filter (path: lib.hasSuffix ".nix" (toString path))
      (lib.filesystem.listFilesRecursive directory);

in {

  # The default imports for the system
  imports = [

    # First is Home Manager
    "${homeManager}/nixos"

    # Lanzaboote
    lanzaboote.nixosModules.lanzaboote

    # Exceptions
    ../common/exceptions.nix

  ]
  # Remaining files
  ++ listModules ../common/main;

  # Set Home Manager to use global pkgs
  home-manager.useGlobalPkgs = true;

  # Import the files needed for the Home Manager package
  home-manager.users."${config.mine.user.name}" = { ... }: {

    # Default imports for Home Manager
    imports = listModules ../common/manager;

  };

}
