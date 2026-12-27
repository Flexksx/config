{...}: {
  flake.modules.nixos.hardware = {
    pkgs,
    lib,
    config,
    ...
  }: let
    plymouthThemeName = "hexagon_dots";
  in {
    boot = {
      loader = {
        systemd-boot.enable = true;
        efi.canTouchEfiVariables = true;
        systemd-boot.configurationLimit = 10;
      };
      plymouth = {
        enable = true;
        theme = plymouthThemeName;
        themePackages = with pkgs; [
          (adi1090x-plymouth-themes.override {
            selected_themes = [plymouthThemeName];
          })
        ];
      };
      kernelPackages = pkgs.linuxPackages_latest;
      extraModulePackages = with config.boot.kernelPackages; [ddcci-driver];
      kernelModules = ["ddcci-backlight"];
      initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "usbhid"
        "usb_storage"
        "sd_mod"
      ];
    };

    services.fwupd.enable = true;
    services.libinput.enable = true;

    # Noctalia reads battery state over the system bus from org.freedesktop.UPower.
    # Without the daemon there is no device object, so the battery widget renders nothing.
    services.upower.enable = true;

    services.logind.settings.Login.HandleLidSwitchExternalPower = "ignore";

    hardware = {
      i2c.enable = true;
      enableRedistributableFirmware = true;
    };

    networking.useDHCP = lib.mkDefault true;
    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  };
}
