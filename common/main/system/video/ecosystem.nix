{ pkgs, lib, config, ... }:

lib.mkIf config.mine.graphics.enable

{

  # Enable weylus
  programs.weylus = lib.mkIf config.mine.graphics.weylus {
    enable = true;
    users = [ config.mine.user.name ];
  };

  # Email
  programs.evolution = {
    enable = true;
    plugins = [ pkgs.evolution-ews ];
  };

  # Enable Chromium custom configs
  programs.chromium = {

    # Enable Chromium
    enable = true;

    # Default search provider
    defaultSearchProviderSearchURL = "https://duckduckgo.com/" +
      "?kav=1&kp=-2&k1=-1&kk=-1&kaj=m&kak=-1&" +
      "kax=-1&kaq=-1&kap=-1&kao=-1&kau=-1&" +
      "q={searchTerms}";
    defaultSearchProviderSuggestURL = "https://ac.duckduckgo.com" +
    "/ac/?q={searchTerms}&type=list";

    # Initial settings
    initialPrefs = pkgs.reference.more.chromium.preferences;

    # Extensions for all browsers
    # All extensions should be open source and checked
    extensions = config.mine.browser.common;

    # Managed policies (enforced)
    extraOpts = pkgs.reference.more.chromium.policies.managed // config.mine.browser.policies;

    # Recommended policies (user overridable)
    # extraOptsRecommended = pkgs.reference.more.chromium.policies.recommended;

  };

  # TODO 26.11 extraOptsRecommended

  # Add recommended policies as well
  environment.etc."chromium/policies/recommended/default.json".text = builtins.toJSON {};
  environment.etc."chromium/policies/recommended/extra.json".text = builtins.toJSON pkgs.reference.more.chromium.policies.recommended;

}
