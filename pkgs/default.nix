{ lib, pkgs, ... }:

let

  # Return immediate subdirectories in alphabetical order
  listDirs = path:
    if builtins.pathExists path then
      builtins.attrNames (lib.filterAttrs
        (_: type: type == "directory")
        (builtins.readDir path))
    else
      [];

  # Load custom packages into a shared dependency scope
  packageFiles = path: packages:
    lib.makeScope packages.newScope (self:
      lib.genAttrs (listDirs path) (name:
        self.callPackage (path + "/${name}") {}));

  folders = {
    stable = ./stable;
    unstable = ./unstable;
    options = ./options;
  };

  # Independent stable and unstable package scopes
  stablePackages = packageFiles folders.stable pkgs;
  unstablePackages = packageFiles folders.unstable pkgs.unstable;

in {

  imports = map (name: folders.options + "/${name}")
    (listDirs folders.options);

  nixpkgs.overlays = [
    (_final: _prev: {
      custom = stablePackages // {
        unstable = unstablePackages;
      };
    })
  ];

}
