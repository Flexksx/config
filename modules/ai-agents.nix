{...}: let
  nix-cache = import ./_nix-cache.nix;
in {
  flake.modules.nixos.claude-code-cache = nix-cache {
    url = "claude-code.cachix.org";
    key = "claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk=";
  };
  flake.modules.nixos.codex-cache = nix-cache {
    url = "codex-cli.cachix.org";
    key = "codex-cli.cachix.org-1:1Br3H1hHoRYG22n//cGKJOk3cQXgYobUel6O8DgSing=";
  };

  flake.modules.homeManager.ai-agents = {
    pkgs,
    inputs,
    inputPackages,
    ...
  }: let
    unstable = import inputs.nixpkgs-unstable {
      system = pkgs.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  in {
    config = {
      home.packages = [
        inputPackages.claude-code.claude-code
        inputPackages.codex-cli-nix.default
        unstable.github-copilot-cli
        inputPackages.opencode.opencode
        inputPackages.pi.pi
        inputPackages.antigravity-nix.default
        inputPackages.antigravity-nix.google-antigravity-cli
        pkgs.nodejs
        unstable.bun
      ];
    };
  };
}
