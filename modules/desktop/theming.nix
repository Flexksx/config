{...}: {
  flake.modules.homeManager.theming = {pkgs, ...}: let
    themeScriptPath = ../../dotfiles/scripts/themes/theme.sh;
  in {
    dconf.settings."org/gnome/desktop/interface" = {
      gtk-theme = "Adwaita";
      icon-theme = "Adwaita";
    };

    # Qt
    qt = {
      enable = true;
      platformTheme.name = "xdgdesktopportal";
    };

    # Dark/light mode
    services.darkman = {
      enable = true;
      settings = {
        lat = 47.0;
        lng = 28.8;
      };
      darkModeScripts.color-scheme = ''
        ${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'"
      '';
      lightModeScripts.color-scheme = ''
        ${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/color-scheme "'prefer-light'"
      '';
    };

    systemd.user.startServices = "sd-switch";

    home.packages = with pkgs; [
      # GTK tooling
      adwaita-icon-theme
      glib
      dconf
      gsettings-desktop-schemas
      # Qt tooling
      kdePackages.qtdeclarative
      kdePackages.qtbase
      qt6.qtimageformats
      qt6.qtsvg
      # Vicinae icons
      papirus-icon-theme
      # Darkman portal
      xdg-desktop-portal-gtk
      # Color scheme generator
      matugen
      # Theme switcher script
      (pkgs.writeShellScriptBin "theme" (builtins.readFile themeScriptPath))
    ];
  };
}
