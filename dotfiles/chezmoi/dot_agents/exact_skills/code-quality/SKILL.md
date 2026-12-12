---
name: code-quality
description: >
  Code quality rules for behavior, unnecessary abstractions, control flow, comments and error handling, with deterministic self-checks in `scripts/cli.py`.
  Use on any coding task, or when asked for a self-check, code review or quality gate.
  Use it even for a one-line change, because skipped checks can miss problems.
  Supports Python, TypeScript, and Java.
  Do not use for design decisions or module boundaries; use the software-engineering skill instead.
---

# Code quality

## Strategic review

1. Load the software-engineering skill.
2. Identify each mandated principle and its applicability conditions.
3. Inspect changed code against each applicable principle.
4. Fix valid violations or report constraints that prevent fixing them.
5. Use the test-writing skill to assess test adequacy.

## Tactical Rules

Remove unnecessary code that future readers must evaluate and maintain.
Apply these rules during implementation and review:

- Remove wrappers that only forward work without adding a meaningful boundary.
- Prefer functions or modules over classes that hold no state, unless the class serves a necessary interface.
- Avoid boolean parameters that select behavior; prefer separate operations when practical.
- Make code clear through names and structure instead of comments.
- Handle errors explicitly; do not silently ignore exceptions.
- Simplify complex conditions and long boolean chains.
- Reduce deep nesting and replace nested ternaries with clear control flow.

See `references/thin-abstractions.md` for the cost of unnecessary indirection.
Use judgment: these rules identify review candidates, not automatic fixes.

## Portable tool configurations

Copy the starting configurations from `references/ruff.toml`, `references/ty.toml` and `references/biome.json` into a project when requested.
Adapt them to the project's Python version, source layout, dependencies and existing conventions.
Match the Biome schema version to the project's installed Biome version.
These configurations do not replace the self-check entrypoint.

## Self-check CLI

Run the check on changed files before finishing a coding task.
Review every finding and fix valid issues.

```sh
# Preferred: includes the Python checks that require ruff.
uv run --project <skill-dir> python <skill-dir>/scripts/cli.py check <paths...>

# Fallback: reports checks with missing runtimes as skipped.
python3 <skill-dir>/scripts/cli.py check <paths...>

# Incorrect: check requires at least one path.
# python3 <skill-dir>/scripts/cli.py check
```

Bun and Java dependencies are required for their respective scanners.
Use `list` to see rule IDs and `--rule <id>` to select one.
Use `--fail-on-findings` to fail CI when findings exist.
See `references/findings-contract.md` for finding fields and exit codes.
Rule manifests in `scripts/code_quality/rules/*/rule.json` define scanner routing.
