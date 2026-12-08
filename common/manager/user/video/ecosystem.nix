{ pkgs, lib, osConfig, ... }:

lib.mkIf osConfig.mine.graphics.enable

(let

  # Fonts
  fontsList = with pkgs; [
    # Default
    courier-prime
    # Mine
    apl386 bqn386
    atkinson-hyperlegible-next atkinson-hyperlegible-mono
    # Sane
    roboto roboto-slab roboto-serif roboto-mono roboto-flex
    fira-code fira-code-symbols
    # Japanese
    sarasa-gothic
    # Needed
    noto-fonts noto-fonts-color-emoji
    # Extra
    helvetica-neue-lt-std
    corefonts vista-fonts liberation_ttf
    cascadia-code
    meslo-lg
    aileron
    ];

in
{

  # Config files
  xdg.configFile = {
    # Link the fontconfig conf file
    "fontconfig/fonts.conf".source = "${pkgs.reference.projects.fonts}/fonts.conf";
  };

  # Data files
  xdg.dataFile = let
    inherit (pkgs.reference) projects;
    inherit (pkgs.functions) listCreateLinks;

  in lib.mkMerge [
    {
      # Personal fonts and wallpapers
      "fonts/mine".source = "${projects.fonts}/my-custom-fonts";
      "backgrounds/mine".source = "${projects.images}/wallpapers";
    }

    # Personal themes
    (
      (listCreateLinks "${projects.themes}/collection" "themes") //
      (listCreateLinks "${projects.themes}/openbox" "themes")
    )

    # Personal icons and cursors
    (listCreateLinks "${projects.icons}/my-icons-collection" "icons")
    (listCreateLinks "${projects.cursors}/my-x11-cursors" "icons")

    # VST plugins
    (lib.mkIf osConfig.mine.production.audio {
      "vst/zynaddsubfx".source = "${pkgs.zynaddsubfx}/lib/vst";
      "vst/lsp".source = "${pkgs.lsp-plugins}/lib/vst";
    })

  ];

  # Profile picture
  home.file.".face".source = "${pkgs.reference.projects.images}/images/transparent.png";

  # Cursor
  home.pointerCursor = {
    enable = true;
    package = pkgs.custom.breeze;
    inherit (osConfig.mine.graphics.cursor) name size;
  };

  # Fonts
  fonts.fontconfig.enable = true;

  # Fonts, icons, cursors and themes
  home.packages = fontsList ++ (with pkgs; [
    # Icon
    papirus-icon-theme
    # Cursors
    graphite-cursors
    # Themes
    gnome-themes-extra
    graphite-gtk-theme
  ]);


  # Add a service to manage mpris headset support
  services.mpris-proxy.enable = osConfig.mine.bluetooth;

  # Home Manager programs
  programs = {

    # Enable Chromium
    chromium = {
      enable = true;
      package = pkgs."${osConfig.mine.browser.name}".override { enableWideVine = true; };
    };

    # Enable vscode
    vscodium = {
      enable = true;
      package = pkgs.vscodium-fhsWithPackages (ps: with ps; [
        rustup zlib openssl.dev pkg-config
        clang-tools
        nixd nixfmt
      ]);
      # Normal
      profiles.default = {
        extensions = with pkgs.vscode-extensions; [
          # Theme
          pkief.material-icon-theme
          uloco.theme-bluloco-light
          miguelsolorio.min-theme
          github.github-vscode-theme
          egirlcatnip.adwaita-github-theme
          zhuangtongfa.material-theme
          # Code
          jnoortheen.nix-ide
          ms-python.python
          ms-vscode.powershell
          llvm-vs-code-extensions.vscode-clangd
          rust-lang.rust-analyzer
          yzhang.markdown-all-in-one
          shopify.ruby-lsp
          # IDE
          # eamodio.gitlens
          gruntfuggly.todo-tree
          # Formatting
          xaver.clang-format
          esbenp.prettier-vscode
          foxundermoon.shell-format
          streetsidesoftware.code-spell-checker
          # Typing
          # ltex-plus.vscode-ltex-plus
        # Custom Marketplace extensions
        ] ++ pkgs.vscode-utils.extensionsFromVscodeMarketplace [
          {
            name = "vscode-theme-onelight";
            publisher = "akamud";
            version = "2.3.0";
            sha256 = "sha256-CTD0s2lRMCi/WCGr6dP1Utrvtsdcbg4srRcrZJSFDqU=";
          }
          {
            name = "cisco";
            publisher = "jamiewoodio";
            version = "1.9.1";
            sha256 = "sha256-CHvB6UspXnyui0uwykB+UrMp+IDZsaym7hX6rq68FUM=";
          }
          {
            name = "monkey-c";
            publisher = "garmin";
            version = "1.1.3";
            sha256 = "sha256-B2vpsgBn44EresrF3kKjWzsvFIHwnGZU1Nj1v6G6J9o=";
          }
        ];
        # User settings
        userSettings = pkgs.reference.more.codium.settings;
      };
    };

    # Enable mpv with configuration
    mpv = {
      enable = true;
      config = pkgs.reference.more.mpv.settings;
    };

    # Configuration for alacritty
    alacritty = {
      enable = true;
      # All the settings
      settings = pkgs.reference.more.alacritty;
    };

  };

  # Services
  services.nextcloud-client = {
    enable = osConfig.mine.graphics.cloud;
    startInBackground = true;
  };
  systemd.user.services = lib.mkIf osConfig.mine.graphics.cloud {
    nextcloud-client = {
      Unit.PartOf = lib.mkForce [ ];
      Unit.After = lib.mkForce [ "xdg-desktop-portal.service" ];
      Install.WantedBy = lib.mkForce [ "xdg-desktop-portal.service" ];
      Service.Type = "Idle";
    };
  };

})
