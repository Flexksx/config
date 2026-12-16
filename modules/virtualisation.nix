{...}: {
  flake.modules.nixos.virtualisation = {...}: {
    virtualisation.docker = {
      enable = true;
      enableOnBoot = false;
    };
    virtualisation.libvirtd.enable = true;
  };
}
