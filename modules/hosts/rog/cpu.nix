{...}: {
  flake.modules.nixos-rog.cpu = {
    inputs,
    pkgs,
    ...
  }: let
    asusctl = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.asusctl;
    rogControlCenterStartup = pkgs.writeShellApplication {
      name = "rog-control-center-startup";
      runtimeInputs = with pkgs; [systemd ripgrep];
      text = builtins.readFile ../../../dotfiles/scripts/rog-control-center-startup.sh;
    };
  in {
    boot.kernelParams = ["amd_pstate=active"];

    services.asusd = {
      enable = true;
      package = asusctl;
    };
    services.scx-loader = {
      enable = true;
      config.default_sched = "scx_bpfland";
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
