{...}: let
  nix-cache = import ../_nix-cache.nix;
in {
  flake.modules.nixos.ghostty-cache = nix-cache {
    url = "ghostty.cachix.org";
    key = "ghostty.cachix.org-1:QB389yTa6gTyneehvqG58y0WnHjQOqgnA+wBnpWWxns=";
  };

  flake.modules.homeManager.terminal = {
    config,
    lib,
    pkgs,
    inputs,
    ...
  }: let
    pkgs-unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
    cfg-script = pkgs.writeShellScriptBin "cfg" (builtins.readFile ../../dotfiles/scripts/cfg.sh);
    power-script = pkgs.writeShellScriptBin "power" (builtins.readFile ../../dotfiles/scripts/power.sh);
  in {
    home.packages = with pkgs; [
      cfg-script
      power-script
      inputs.turb.packages.${pkgs.stdenv.hostPlatform.system}.default
      inputs.slackcli.packages.${pkgs.stdenv.hostPlatform.system}.default
      nh
      nvd
      nix-output-monitor
      cmatrix
      cbonsai
      gitui
      procs
      lazydocker
      oxker
      kubetui
      gping
      alejandra
      deadnix
      statix
      shellcheck
      fzf
      television
      xh
      chezmoi
      tree
      grim
      grimblast
      slurp
      killall
      wl-clipboard
      yt-dlp
      socat
      pass
      libnotify
      pciutils
      ripgrep
      fd
      appimage-run
      fastfetch
      pipes-rs
      dust
      broot
      ast-grep
      csvlens
      gophertube
      rumdl
      shfmt
      taplo
      yamlfmt
      lefthook
      just
      pandoc
      gdrive3
      eza
      zoxide
      atuin
      neovim
      zellij
    ];

    home.sessionVariables = {
      NH_FLAKE = "/home/${config.home.username}/config";
      OBSIDIAN_VAULT = lib.mkDefault "${config.home.homeDirectory}/Obsidian/obsidian-vault";
    };

    programs = {
      bat = {
        enable = true;
        config = lib.mkForce {};
      };

      direnv = {
        enable = true;
        nix-direnv.enable = true;
      };

      ghostty = {
        enable = true;
        package = pkgs-unstable.ghostty;
      };
    };
  };
}
