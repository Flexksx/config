{...}: {
  flake.modules.nixos-rog.cpu = {pkgs, ...}: let
    rogControlCenterStartup = pkgs.writeShellApplication {
      name = "rog-control-center-startup";
      runtimeInputs = with pkgs; [systemd ripgrep];
      text = builtins.readFile ../../../dotfiles/scripts/rog-control-center-startup.sh;
    };
  in {
    boot.kernelParams = ["amd_pstate=active"];

    services.asusd = {
      enable = true;
      package = pkgs.asusctl;
    };
    services.scx-loader = {
      enable = true;
      config.default_sched = "scx_bpfland";
    };

    systemd.user.services.rog-control-center = {
      description = "ROG Control Center";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      after = ["graphical-session.target"];
      serviceConfig = {
        ExecStartPre = "${rogControlCenterStartup}/bin/rog-control-center-startup";
        ExecStart = "${pkgs.asusctl}/bin/rog-control-center";
      };
    };
  };
}
