{inputs, ...}: {
  systems = [
    "aarch64-linux"
    "i686-linux"
    "x86_64-linux"
    "aarch64-darwin"
    "x86_64-darwin"
  ];

  flake.modules.nixos.nix = {
    lib,
    config,
    ...
  }: let
    flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
  in {
    nix = {
      settings = {
        experimental-features = ["nix-command" "flakes"];
        flake-registry = "";
        nix-path = config.nix.nixPath;
        max-jobs = "auto";
        cores = 0;
        keep-outputs = true;
        keep-derivations = true;
        connect-timeout = 5;
        download-buffer-size = "64M";
        max-substitution-jobs = 32;
        substituters = [
          "https://nix-community.cachix.org"
        ];
        trusted-public-keys = [
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        ];
      };
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
      optimise.automatic = true;
      registry = lib.mapAttrs (_: flake: {inherit flake;}) flakeInputs;
      nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
    };
  };

  flake.modules.nixos.nixpkgs = {...}: {
    nixpkgs.config.allowUnfree = true;
  };

  flake.modules.homeManager.nixpkgs = {...}: {
    nixpkgs = {
      config = {
        allowUnfree = true;
        permittedInsecurePackages = ["electron-39.8.10"];
      };
    };
  };
}
