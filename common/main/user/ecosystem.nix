{ pkgs, lib, config, ... }:
let

  # Create a set with the configurations
  configFiles = {
    # Shell configuration
    bash = ''
      source "${pkgs.reference.projects.shell}/shell/shell.bash"
      source "${pkgs.reference.projects.desktop}/programs/functions/functions.bash"
    '';
    # TMUX configuration
    tmux = builtins.readFile "${pkgs.reference.projects.shell}/tmux/tmux.conf";
    # Vim configuration
    vim = ''
      source ${pkgs.reference.projects.vim}/vimrc.vim
    '';
  };

  # Create the program set for users
  programsSet = {
    bash = {
      enable = true;
      # My files should always be at the end
      initExtra = configFiles.bash;
    };
    tmux = {
      enable = true;
      extraConfig = configFiles.tmux;
    };
    neovim = {
      enable = true;
      extraConfig = configFiles.vim;
      viAlias = true;
      vimAlias = true;
      vimdiffAlias = true;
      withRuby = true;
      withPython3 = true;
      plugins = with pkgs.vimPlugins; [
        coc-nvim
        vim-nix
        vim-fugitive
        vim-gitgutter
        vim-surround
        haskell-vim
        vim-lsp
      ];
    };
  };

in
{

  # Add Wireshark
  programs.wireshark = {
    enable = config.mine.graphics.enable;
    dumpcap.enable = false;
  };

  # Enable bash auto completion
  programs.bash.completion.enable = true;

  # Enable GnuPG
  programs.gnupg.agent.enable = true;

  # Enable Waydroid
  virtualisation.waydroid.enable = config.mine.services.virtual.android;
  # Keep networking off until requested
  systemd.services.waydroid-container.wantedBy = lib.mkIf
    (config.mine.graphics.enable && config.mine.services.virtual.android)
    (lib.mkForce []);

  # Office software for graphical systems (Does not work with Home Manager)
  users.users.${config.mine.user.name}.packages =
    lib.optional config.mine.graphics.enable pkgs.libreoffice;

  # Configure base packages for the root user as well
  home-manager.users.root = { ... }: {
    programs = programsSet;
    home.stateVersion = config.system.stateVersion;
  };

  # Configure packages for main user
  home-manager.users."${config.mine.user.name}" = { ... }: {

    # Configure XDG custom folders
    xdg.userDirs = let
      commonBase = "$HOME/home";
      altBase = "$HOME/play";
    in {
      enable = true;
      setSessionVariables = true;
      #
      desktop = "${commonBase}/desktop";
      documents = "${commonBase}/docs";
      download = "${commonBase}/downloads";
      music = "${commonBase}/mus";
      pictures = "${commonBase}/pics";
      videos = "${commonBase}/vids";
      projects = "${altBase}/projects";
      publicShare = "${altBase}/pub";
      templates = "${altBase}/templates";
    };

    # Virtualisation firmware and guest drivers
    xdg.configFile = lib.optionalAttrs (!config.mine.minimal) (
      {
        "virt/qemu".source = "${pkgs.qemu}/share/qemu";
        "virt/win/qemu".source = pkgs.virtio-win;
        "virt/win/spice".source = pkgs.win-spice;
      } // lib.optionalAttrs (!pkgs.stdenv.hostPlatform.isAarch) {
        "virt/ovmf".source = pkgs.OVMFFull.fd;
      }
    );

    # Default program configurations
    programs = programsSet //
    {

      # Configure Git
      git = {
        enable = true;
        settings = {
          user.name = config.mine.user.git.name;
          user.email = config.mine.user.git.email;
          pull.rebase = false;
          init.defaultBranch = "master";
        };
        package = pkgs.gitFull;
      };

      # Delta
      delta = {
        enable = true;
        enableGitIntegration = true;
      };

      # SSH configuration
      ssh = {
        enable = true;
        enableDefaultConfig = false;
        settings."*" = {  # All servers
          ServerAliveInterval = 60;
          ServerAliveCountMax = 5;
        };
      };

    };

    # Arduino libraries on supported non-minimal systems
    xdg.dataFile = lib.optionalAttrs
      (!pkgs.stdenv.hostPlatform.isAarch && !config.mine.minimal) {
        "arduino".source = "${pkgs.arduino}/share/arduino";
      };

    # Set the state version for the user
    home.stateVersion = config.system.stateVersion;

  };

}
