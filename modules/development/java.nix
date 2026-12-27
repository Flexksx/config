{...}: {
  flake.modules.homeManager.java = {pkgs, ...}: {
    home.packages = [pkgs.openjdk17];
  };
}
