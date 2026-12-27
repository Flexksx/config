{...}: {
  flake.modules.homeManager.git = {pkgs, ...}: {
    home.packages = [
      pkgs.delta
      pkgs.gh
    ];
  };
}
