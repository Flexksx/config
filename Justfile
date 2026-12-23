_root := justfile_directory()

@_default:
    @just --list --list-submodules

mod format '.just/format/Justfile'

build:
    nix build --no-link .#nixosConfigurations.nixos.config.system.build.toplevel

eval:
    nix eval --raw .#nixosConfigurations.nixos.config.system.build.toplevel.drvPath

ci:
    ast-grep test -c {{_root}}/dotfiles/chezmoi/dot_agents/exact_skills/code-quality/sgconfig.yml --skip-snapshot-tests
    alejandra -c {{_root}}
    deadnix --fail {{_root}}
    statix check {{_root}}
    bun x biome check {{_root}}
    stylua --check {{_root}}
    scripts/check-lua-comments.sh
    scripts/check-shell-comments.sh
    rumdl fmt --check {{_root}}
    find {{_root}} -type f -name '*.sh' -not -path '*/.git/*' -not -path '*/.direnv/*' -not -path '*/.cache/*' -not -path '*/node_modules/*' -print0 | xargs -0 -r shellcheck
    find {{_root}} -type f -name '*.sh' -not -path '*/.git/*' -not -path '*/.direnv/*' -not -path '*/.cache/*' -not -path '*/node_modules/*' -print0 | xargs -0 -r shfmt -d
    find {{_root}} -type f -name '*.toml' -not -path '*/.git/*' -not -path '*/.direnv/*' -not -path '*/.rumdl_cache/*' -not -path '*/.cache/*' -not -path '*/node_modules/*' -print0 | xargs -0 -r taplo fmt --check
    yamlfmt -gitignore_excludes -lint .
