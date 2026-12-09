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

**Functional core, imperative shell**

See `../software-engineering/references/functional-core-imperative-interface.md` for guidance.

Like unrepresentable states, this principle prevents a category of problems by design.
Keep external effects out of the core, so domain decisions cannot perform them.
Pass explicit inputs to the core and return results for the shell to act on.
The shell loads data, persists results and handles external failures.

```python
from datetime import date

# Avoid: the decision depends on a hidden clock and sends an email.
def notify_if_overdue(invoice, mailer):
    if invoice.due_date < date.today():
        mailer.send_reminder(invoice)

# Prefer: the core decides from explicit inputs; the shell performs the effect.
def is_overdue(due_date: date, today: date) -> bool:
    return due_date < today

def notify_if_overdue(invoice, mailer):
    if is_overdue(invoice.due_date, date.today()):
        mailer.send_reminder(invoice)
```

**Domain-driven design**

See `../software-engineering/references/domain-driven-design.md` for guidance.

Use domain terms in code and tests so the model reflects the business rules.
Place each rule in the domain model that controls the relevant state or transition.
Keeping rules in the model prevents callers from applying different versions of the same rule.

```text
# Avoid: callers decide independently whether an order can be cancelled.
checkout -> checks order status -> changes status
support  -> changes status

# Prefer: callers request the transition; the order enforces its rule.
checkout -> cancel order -> order checks its status
support  -> cancel order -> order checks its status
```

**Value objects**

See `../software-engineering/references/domain-driven-design.md` for guidance.

Represent a domain concept by its value, not an identity, and keep it immutable.
Enforce its rules when creating it so consumers can rely on those rules without repeating validation.

```python
from dataclasses import dataclass
from datetime import date

# Avoid: callers must check the same range everywhere.
def reserve_room(start: date, end: date) -> None:
    if start >= end:
        raise ValueError("Start must precede end")

# Prefer: construction enforces the rule once for every consumer.
@dataclass(frozen=True)
class DateRange:
    start: date
    end: date

    def __post_init__(self) -> None:
        if self.start >= self.end:
            raise ValueError("Start must precede end")
```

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
