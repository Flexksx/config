{
  description = "Your new nix config";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    claude-code.url = "github:sadjow/claude-code-nix";
    codex-cli-nix.url = "github:sadjow/codex-cli-nix";
    opencode.url = "github:anomalyco/opencode/v2.1.2";
    pi.url = "github:earendil-works/pi/stable";
    turb = {
      url = "github:flexksx/turb";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    slackcli.url = "github:Flexksx/slackcli";
    moldsign = {
      url = "github:Flexksx/moldsign";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser.url = "github:0xc000022070/zen-browser-flake";
    apple-fonts.url = "github:Lyndeno/apple-fonts.nix";
    yazi.url = "github:sxyazi/yazi";

    hyprland.url = "github:hyprwm/Hyprland/v0.57.2";
    hyprdisplay = {
      url = "github:Flexksx/hyprdisplay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # pinned: 244cf683 is the last rev compatible with hyprland v0.57.2
    hypr-dynamic-cursors = {
      url = "github:VirtCode/hypr-dynamic-cursors/244cf683175f43c4144c8131972b810deaa7b977";
      inputs.hyprland.follows = "hyprland";
    };

    noctaliav5.url = "github:noctalia-dev/noctalia";
    mcmojave-hyprcursor.url = "github:libadoxon/mcmojave-hyprcursor";
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree [./modules]);
}
