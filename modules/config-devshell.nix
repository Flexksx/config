{...}: {
  perSystem = {pkgs, ...}: {
    devShells.default = pkgs.mkShell {
      packages = with pkgs; [
        just
        lefthook
        alejandra
        deadnix
        statix
        shellcheck
        stylua
        rumdl
        shfmt
        taplo
        yamlfmt
        bun
      ];
    };
  };
}
