{inputs, ...}: let
  flake-packages = {pkgs, ...}: {
    _module.args.inputPackages = builtins.mapAttrs (_: input: input.packages.${pkgs.stdenv.hostPlatform.system}) inputs;
  };
in {
  flake.modules.nixos.flake-packages = flake-packages;
  flake.modules.homeManager.flake-packages = flake-packages;
}
