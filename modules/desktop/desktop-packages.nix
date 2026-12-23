{...}: {
  flake.modules.homeManager.home-packages = {
    pkgs,
    inputPackages,
    ...
  }: let
    musicPackages = with pkgs; [
      mpd
      mpc

      cava
      playerctl
    ];

    desktopPackages = with pkgs; [
      telegram-desktop
      slack
      discord
      scrcpy
      kdePackages.qttools

      gpu-screen-recorder-gtk
      gpu-screen-recorder

      google-chrome
      obsidian
      libreoffice-qt
      onlyoffice-desktopeditors
      postman
      dbeaver-bin
      fragments
      nautilus
      bitwarden-cli
      inputPackages.zen-browser.default
      awww
      quickshell
      vicinae

      evince
      gnome-frog
      gnome-characters
      luminance
      waypaper
      nwg-displays
      pavucontrol
      icon-library
      libappindicator
      imv
      mpv
      mission-center
    ];

    systemSettingPackages = with pkgs; [
      upower
      ddcutil
      ddcui
      brightnessctl
      lm_sensors
      btop
      glib
      gsettings-desktop-schemas
      hunspell
    ];

    themingPackages = with pkgs; [
      material-symbols
      inputPackages.mcmojave-hyprcursor.default
    ];
  in {
    home.packages = musicPackages ++ desktopPackages ++ systemSettingPackages ++ themingPackages;

    programs = {
      zathura.enable = true;
      obs-studio = {
        enable = true;
        plugins = with pkgs.obs-studio-plugins; [
          wlrobs
          obs-backgroundremoval
          obs-pipewire-audio-capture
        ];
      };
    };

    targets.genericLinux.nixGL.vulkan.enable = true;
  };
}
