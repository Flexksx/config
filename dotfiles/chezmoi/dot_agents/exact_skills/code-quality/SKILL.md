---
name: code-quality
description: >
  Code quality guidance for behavior, unnecessary abstractions, control flow, comments and error handling, with ast-grep search templates wired through `sgconfig.yml` and reference configs for Ruff, ty and Biome.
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
   For new or changed domain and UI contracts, [check the type contract](../make-illegal-states-unrepresentable/SKILL.md#3-encode-and-check-the-contract) when the design relies on typed states, transitions or outcomes.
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

Use judgment: these rules identify review candidates, not automatic fixes.

### Thin abstractions

Each layer of indirection adds a name for readers to resolve.
Chained wrappers multiply those lookups, stateless classes group functions behind an object, and boolean switches hide two behaviors behind one signature.
Review these shapes early: removing an unnecessary layer gets harder as callers depend on it.

A structural match identifies a review candidate, not proof of a problem.
Keep a layer if it serves a meaningful boundary or a required interface, and name it for that role.
Otherwise, call the underlying operation directly, use functions or modules, or split the behaviors into separate operations.

Before removing a forwarding function, compare its accepted inputs with the callee's.
If the wrapper carries a business precondition and the callee owns that rule, narrow the callee before removing the wrapper.
Do not unwrap or cast away the narrower type to make the direct call compile.

## Project lint and type-check defaults

These reference configs capture Cristian's preferred rules and settings for Ruff, ty and Biome.
Consult them whenever you set up, change or review one of these tools, even if the user does not mention the configs.
Use `python-config/ruff.toml` and `python-config/ty.toml` as the Python defaults and `ts-config/biome.json` as the JS/TS default.
For a new config, start from the reference and adapt it to the project's language versions, source layout and dependencies.
For an existing config, use the reference to identify relevant gaps while preserving deliberate project choices.
Do not rewrite an unrelated config during a coding task.
Match the Biome schema version to the project's installed Biome version.
Run the project's own lint and type-check commands alongside the ast-grep checks.

## Ast-grep search templates

This skill ships preconfigured ast-grep templates for finding potential code-quality violations.
Use the templates as review prompts, not proof of a violation.

### Run all rules

The skill's `sgconfig.yml` loads every bundled rule from `ast-grep/rules/`.
From the project directory, run:

```sh
ast-grep scan -c "$HOME/.agents/skills/code-quality/sgconfig.yml" --report-style short --inspect summary .
```

Replace `.` with the changed source paths for a focused check before finishing a coding task.
Use the scan summary to confirm ast-grep visited the intended files.
In a config checkout, pass the checkout's `sgconfig.yml` path instead.

### Available rules

| Rule                    | Languages                 | Reports                                                                            |
| ----------------------- | ------------------------- | ---------------------------------------------------------------------------------- |
| no-boolean-parameter    | JS, TS, TSX, Java         | Boolean parameter types or literal boolean defaults, as supported by the language. |
| no-comments             | JS, TS, TSX, Python, Java | Comments other than recognized directives.                                         |
| no-complex-if-condition | JS, TS, TSX, Java         | If conditions with more than two boolean checks.                                   |
| no-deep-nesting         | JS, TS, TSX, Java         | Control flow at the fourth nesting level.                                          |
| no-empty-block          | Java                      | Empty control-flow blocks and initializers.                                        |
| no-long-boolean-chain   | JS, TS, TSX, Python, Java | Expressions with more than three checks.                                           |
| no-nested-ternary       | Python, Java              | Nested conditional expressions.                                                    |

Use Ruff for Python boolean parameters, complex conditions, deep nesting and empty exception handlers.
Use Biome for JS/TS nested ternaries, empty blocks and stateless classes.
Review thin wrappers and Python stateless classes manually.
The Java long-chain template counts `&&` and `||`, not bitwise operators.

To run one template, select the rule and language under `ast-grep/rules/<rule-name>/<language>.yaml`.

```sh
ast-grep scan --rule <skill-dir>/ast-grep/rules/no-boolean-parameter/ts.yaml <paths...>
```

Run `ast-grep test -c <skill-dir>/sgconfig.yml --skip-snapshot-tests` when editing the templates.
