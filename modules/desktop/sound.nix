{...}: {
  flake.modules.nixos.sound = {pkgs, ...}: {
    security.rtkit.enable = true;

    security.pam.loginLimits = [
      {
        domain = "@audio";
        item = "memlock";
        type = "-";
        value = "unlimited";
      }
    ];

    services.pipewire = {
      enable = true;
      pulse.enable = true;
      alsa.enable = true;
      extraConfig.jack."10-low-latency" = {
        "jack.properties"."node.latency" = "256/48000";
      };
    };

    environment.systemPackages = with pkgs; [
      usbutils
      pciutils
      pipewire
      pipewire.jack
    ];
  };

  flake.modules.homeManager.sound = {
    lib,
    pkgs,
    ...
  }: let
    guitarixWithPipewire = pkgs.symlinkJoin {
      name = "guitarix-with-pipewire";
      paths = [pkgs.guitarix];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        rm "$out/bin/guitarix"
        makeWrapper ${lib.getExe' pkgs.pipewire.jack "pw-jack"} "$out/bin/guitarix" \
          --add-flag ${lib.getExe pkgs.guitarix}
      '';
    };
  in {
    home.packages = with pkgs; [
      ncmpcpp
      ncspot
      spotify-player
      spotify
      resonance
      easyeffects
      guitarixWithPipewire
    ];
  };
}
