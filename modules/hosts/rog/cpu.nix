{...}: {
  flake.modules.nixos-rog.cpu = {
    inputs,
    pkgs,
    ...
  }: let
    asusctl = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.asusctl;
    powerProfilesMonitorScript = pkgs.writeShellApplication {
      name = "power-profile-monitor";
      runtimeInputs = with pkgs; [
        asusctl
        power-profiles-daemon
        dbus
      ];
      text = builtins.readFile ../../../dotfiles/scripts/rog_powerprofilesctl_fan_curves.sh;
    };
    rogControlCenterStartup = pkgs.writeShellApplication {
      name = "rog-control-center-startup";
      runtimeInputs = with pkgs; [systemd ripgrep];
      text = builtins.readFile ../../../dotfiles/scripts/rog-control-center-startup.sh;
    };
  in {
    boot.kernelParams = ["amd_pstate=active"];

    services.power-profiles-daemon.enable = true;
    services.asusd = {
      enable = true;
      package = asusctl;
    };
    services.scx-loader = {
      enable = true;
      config.default_sched = "scx_bpfland";
    };

    systemd.user.services.power-profile-monitor = {
      description = "Listen for power-profiles-daemon changes and update asusctl fan curves";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      serviceConfig = {
        ExecStart = "${powerProfilesMonitorScript}/bin/power-profile-monitor";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    systemd.user.services.rog-control-center = {
      description = "ROG Control Center";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      after = ["graphical-session.target" "swaync.service"];
      requires = ["swaync.service"];
      serviceConfig = {
        ExecStartPre = "${rogControlCenterStartup}/bin/rog-control-center-startup";
        ExecStart = "${asusctl}/bin/rog-control-center";
      };
    };
  };
}
