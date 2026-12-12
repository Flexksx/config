# Bootstrap template task and toolchain wiring

## Wire package tasks

Keep command bodies in package configuration and scheduling in Moon.

- Define shared adapters in `.moon/tasks/<language>.yml` and select them by tag.
  Set toolchains to system; Nix supplies the tools, not Proto.
- Python adapters run `uv run poe <task>` after `uv sync`.
  Define Poe tasks in `pyproject.toml` and keep tool rules in `ruff.toml` and `ty.toml`.
- Frontend adapters call scripts in `package.json`; start calls the dev script.
  The scaffold excludes inherited tasks without scripts in each package's `moon.yml`.
  Add the script, remove its exclusion, and run `just sync`.
- Override tasks in the package's `moon.yml`.
  Set mergeArgs to replace if you need to discard inherited arguments.
  Override a script with a script, not a command.

## Pin tools with Nix

Put shared tools in `nix/` and package tools in `packages/<name>/nix/devshell.nix`.
The flake loads both trees into one dev shell, so agree on runtime versions across packages.
Name standalone package expressions `_package.nix` so import-tree skips them.
Use `nix build` to verify a package without rebuilding the system.

## Check frontend scaffolds

Review the wizard output before exposing its scripts as repo commands.

- Keep pnpm pinned by Nix: omit the packageManager field and allow dependency build scripts in `pnpm-workspace.yaml` as needed.
- Choose a SvelteKit adapter for the deployment target; adapter-auto can report success without producing output.
  Include `pnpm run check` in lint if the package should type-check there.
- Configure real tools before enabling format, lint, or test on a minimal Nuxt app.
- If a stale Proto shim shadows a Nix tool, remove it from the command path.
