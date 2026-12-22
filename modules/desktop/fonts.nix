{...}: {
  flake.modules.nixos.fonts = {
    pkgs,
    inputs,
    inputPackages,
    ...
  }: let
    pkgs-unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  in {
    fonts = {
      enableDefaultPackages = true;

      packages = with pkgs; [
        noto-fonts
        noto-fonts-cjk-sans
        pkgs-unstable.nerd-fonts.jetbrains-mono
        fira
        noto-fonts-color-emoji
        font-awesome
        material-icons
        material-symbols
        liberation_ttf
        source-serif-pro
        inputPackages.apple-fonts.sf-pro
        inter
        ibm-plex
        lilex
      ];

      fontconfig = {
        enable = true;
        antialias = true;
        hinting = {
          enable = false;
          style = "none";
        };
        subpixel = {
          rgba = "none";
          lcdfilter = "none";
        };
        defaultFonts = {
          sansSerif = ["SF Pro Text" "SF Pro Display" "Inter" "IBM Plex Sans" "Noto Sans"];
          serif = ["Source Serif Pro" "Liberation Serif" "Noto Serif"];
          monospace = ["JetBrainsMono Nerd Font Mono" "SF Mono" "IBM Plex Mono"];
          emoji = ["Noto Color Emoji"];
        };
      };
    };

    environment.sessionVariables = {
      FREETYPE_PROPERTIES = "truetype:interpreter-version=40 cff:no-stem-darkening=0 autofitter:no-stem-darkening=0";
      NIXOS_OZONE_WL = "1";
      MOZ_ENABLE_WAYLAND = "1";
    };
  };
}
