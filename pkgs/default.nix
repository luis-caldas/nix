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

  # Load packages using the supplied package scope
  packageFiles = path: scope:
    lib.genAttrs (listDirs path) (name:
      lib.callPackageWith scope (path + "/${name}") {});

  folders = {
    stable = ./stable;
    unstable = ./unstable;
    options = ./options;
  };

  # Allow custom packages to reference other packages in the same scope
  stablePackages = packageFiles folders.stable
    (pkgs // stablePackages);

  unstablePackages = packageFiles folders.unstable
    ((pkgs.unstable or {}) // unstablePackages);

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
