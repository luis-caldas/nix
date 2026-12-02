{ pkgs, lib, config, ... }:
let

  # Default path for the chosen system file
  systemName = lib.replaceStrings ["\n" " "] ["" ""] (builtins.readFile ../system);
  # Generate the network ID from the system name
  systemId = builtins.substring 0 8 (builtins.hashString "sha512" systemName);

  # Get the system version
  systemVersion = config.system.nixos.release;

  # The owner name
  ownerName = "luis-caldas";

  # Get the unstable nixpkgs
  unstablePkgs = import
    (builtins.fetchTarball { url = "https://github.com/NixOS/nixpkgs/archive/nixos-unstable.tar.gz"; })
    {
      inherit (pkgs.stdenv.hostPlatform) system;
      config = config.nixpkgs.config;
    };

  # Restrict supported architectures to x86 and ARM
  systemArch = with pkgs.stdenv.hostPlatform;
    if isx86 || isAarch then
      parsed.cpu.arch
    else
      throw "The CPU architecture ${parsed.cpu.arch} is not supported";

  # Import all extra configuration files
  extraConfigurations = let
    directory = ../config/extra;
    # Select regular JSON files
    files = lib.filterAttrs
      (name: type: type == "regular" && lib.hasSuffix ".json" name)
      (builtins.readDir directory);
  in lib.mapAttrs'
    (name: _: lib.nameValuePair
      (lib.removeSuffix ".json" name)
      (lib.importJSON (directory + "/${name}")))
    files;

  # Load selected personal projects using their pinned revisions
  myProjects = let
    hashes = lib.importJSON ../config/projects/hashes.json;
    names = (lib.importJSON ../config/projects/list.json).projects;

  in lib.genAttrs' names (repo: let
    # Remove the leading text from the local project name
    name = lib.removePrefix "my" repo;
  in lib.nameValuePair name (pkgs.fetchFromGitHub {
    inherit name repo;
    owner = ownerName;
    rev = hashes.${repo}.commit;
    sha256 = hashes.${repo}.sha256;
  }));

  # My own keys
  keys = let
    all = pkgs.fetchurl {
      url = "https://github.com/${ownerName}.keys";
      hash = "sha256-wlZp/obXRKqMlt0WfLNYZZgT2OSPeDTpmR4NE6eVHK8=";
    };
  in
    builtins.filter (k: k != "")
      (lib.splitString "\n" (builtins.readFile all));

  # Font configurations
  fonts = rec {
    package = pkgs.courier-prime;
    file = "${package}/share/fonts/truetype/CourierPrime-Bold.ttf";
    name = "Courier Prime";
  };

  # Create the verbose string
  verboseString = "building for ${systemName} @ ${systemArch} - ${systemVersion} - ${systemId}";

in {

  # Import all the default options
  imports = [

    # Defaults
    ../config/defaults.nix

    # Functions
    ../lib

    # Containers
    ../config/containers

    # Networking information
    ../config/networks.nix

    # Extra packages and options
    ../pkgs

    # Import the selected system configuration
    (../systems + "/${systemName}")

  ];

  # Set the default hostname
  mine.system.hostname = lib.mkDefault systemName;

  # Show the build message
  warnings = [ verboseString ];

  # Add all the configuration to an overlay
  nixpkgs.overlays = [

    # The overlay
    (final: prev: {

      # New attribute containing the generated information
      reference = {

        # System ID
        id = systemId;

        # Extra configurations that are easier to set with specific files
        more = extraConfigurations // { inherit fonts; };

        # My projects
        projects = myProjects;

        # Owner name
        owner = ownerName;

        # Keys
        inherit keys;

      };

      # Unstable packages
      unstable = unstablePkgs;

    })

  ];

}
