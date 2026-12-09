---
name: code-quality
description: >
  Code quality rules for behavior, unnecessary abstractions, control flow, comments and error handling, with deterministic self-checks.
  Use on any coding task, or when asked for a self-check, code review or quality gate.
  Use it even for a one-line change, because skipped checks can miss problems.
  Do not use for design decisions or module boundaries; use the software-engineering skill instead.
  Supports Python, TypeScript and Java.
---

# Code quality

## Strategical Rules

### Behavior

Behavior is about making code satisfy the business rules it implements.

**Explicit behavior**
An operation's inputs, conditions and outcomes express its behavioral contract.
Callers can identify the required conditions, results, effects and failures.
Hidden inputs, unstated assumptions and silent failures make behavior difficult to predict.

**Enforced invariants**
Domain rules constrain valid states and transitions.
The responsible boundaries exclude or reject invalid states and transitions.
Contradictory states, forbidden transitions and rules left to individual callers permit invalid behavior.

#### Mechanisms

**Make invalid states unrepresentable**

See `../software-engineering/references/unrepresentable-states.md` for guidance.

Model domain states so callers cannot construct forbidden combinations through the intended API.
Compare the combinations permitted by the representation with the combinations allowed by the business rules.
Invalid combinations force consumers to detect and handle states that should not exist.

```python
from dataclasses import dataclass

# Avoid: these flags allow an unpaid order to be refunded.
@dataclass(frozen=True)
class OrderFlags:
    is_paid: bool
    is_refunded: bool

# Prefer: each variant represents one valid payment state.
@dataclass(frozen=True)
class UnpaidOrder:
    pass

@dataclass(frozen=True)
class PaidOrder:
    pass

@dataclass(frozen=True)
class RefundedOrder:
    pass

Order = UnpaidOrder | PaidOrder | RefundedOrder

def pay(order: UnpaidOrder) -> PaidOrder:
    return PaidOrder()

def refund(order: PaidOrder) -> RefundedOrder:
    return RefundedOrder()
```

Expose transitions only for states that permit them.
For example, a refund operation can require a paid order.
Prefer excluding invalid combinations over asking every caller to check them.
Validate external data at runtime, and enforce concurrent state changes at the persistence boundary.

**Design by Contract**
Specify the conditions a caller must satisfy and the guarantees an operation provides in return.
Define invariants that operations must preserve.

**Domain-driven design**
Use domain terms in code and tests so the model reflects the business rules.
Place each rule in the domain model that controls the relevant state or transition.

**Functional core, imperative shell**
Pass explicit inputs to domain decisions and return their results without performing external effects.
Load data, persist results and handle external failures in the imperative shell.

These are strategies, not outcomes; apply them when they solve a demonstrated problem.
Follow the software-engineering skill for design decisions and the test-writing skill for test adequacy.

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
