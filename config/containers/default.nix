{ pkgs, lib, config, ... }@args:
let

  # All information passed on
  information = {
    repo = "local";
  };

  # A base image for all the custom images that will be built on top of it
  baseImage = pkgs.dockerTools.buildImage {

    # Names
    name = "${information.repo}/base";

    # Packages needed for the image
    copyToRoot = with pkgs; [

      # Init
      tini

      # Shell
      bash bashInteractive

      # Tools
      tree
      curl wget
      busybox coreutils
      gnugrep findutils moreutils util-linux

      # Programs
      cron openssl cacert

    ];

    # Script to run at the start as root
    runAsRoot = ''
      #!${pkgs.bash}/bin/bash
      mkdir -p /tmp
      ln -s /etc/ssl/certs/ca-bundle.crt /etc/ssl/certs/ca-certificates.crt
    '';

    # Environment variables for the image
    config.Env = [
      "TZ=${config.mine.system.timezone}"
      "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
    ];

  };

  # Path to all the images
  imagesPath = ./images;

  # Discover container image definitions
  allImages = lib.filterAttrs
    (name: type: type == "regular" && lib.hasSuffix ".nix" name)
    (builtins.readDir imagesPath);

in {

  imports = [

    # Import arion
    ./arion.nix

  ];

  # The functions to the overlay
  nixpkgs.overlays = [

    # The overlay
    (final: prev: {

      # Load container images by their filename
      containers = lib.mapAttrs' (name: _:
        lib.nameValuePair
          (lib.removeSuffix ".nix" name)
          (import (imagesPath + "/${name}") (args // {
            inherit baseImage information;
          }))
      ) allImages;

    })

  ];

}
