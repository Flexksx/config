{...}: {
  flake.modules.nixos.rgb = {
    config,
    lib,
    pkgs,
    ...
  }: let
    i2cModule = {
      amd = "i2c-piix4";
      intel = "i2c-i801";
    };
  in {
    options.rgb.motherboard = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum ["amd" "intel"]);
      default = null;
      description = "Motherboard platform for OpenRGB hardware detection. Null disables OpenRGB.";
    };

    config = lib.mkMerge [
      {
        hardware.openrazer.enable = true;

        environment.systemPackages = with pkgs; [
          openrazer-daemon
          polychromatic
        ];
      }
      (lib.mkIf (config.rgb.motherboard != null) {
        environment.systemPackages = [pkgs.openrgb-with-all-plugins];

        boot.kernelModules = ["i2c-dev" i2cModule.${config.rgb.motherboard}];

        services.udev.packages = [
          (pkgs.runCommand "openrgb-udev-rules" {} ''
            mkdir -p $out/lib/udev/rules.d
            substitute ${./openrgb/60-openrgb.rules} $out/lib/udev/rules.d/60-openrgb.rules \
              --replace-warn /usr/bin/env ${pkgs.coreutils}/bin/env
          '')
        ];

        systemd.user.services.openrgb = {
          description = "OpenRGB";
          wantedBy = ["graphical-session.target"];
          partOf = ["graphical-session.target"];
          after = ["graphical-session.target"];
          serviceConfig = {
            ExecStart = "${lib.getExe pkgs.openrgb-with-all-plugins} --startminimized";
            Restart = "on-failure";
          };
        };
      })
    ];
  };
}
