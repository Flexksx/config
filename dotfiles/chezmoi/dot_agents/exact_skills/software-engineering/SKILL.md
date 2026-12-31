---
name: software-engineering
description: >
  Design judgment for code structure: set module boundaries, define public contracts, and choose
  types, data shapes and names.
  Use before scaffolding or restructuring code in any language, when the repo records conventions
  in `AGENTS.md`, or when a module needs a public API from `index.ts` or `__init__.py`.
  Use it even for one new file, because names and boundaries are where models drift.
  Do not use for language syntax or tooling; use `python-dev`, `java-dev` or `svelte-dev`.
---

# Software Engineering

Rules for decisions that models get wrong when they scaffold code that must hold over time.
Generic best practice is always mandatory: YAGNI, SOLID and KISS.

## Workflow

1. Inspect the existing structure, conventions, and boundaries relevant to the change.
   Use code and other repository evidence to understand existing design flaws rather than assuming they exist.
   Distinguish those findings from changes needed for the task; do not require unrelated refactoring.
   Identify the existing domain types, operations, and behaviors outside the requested change.
   Adapt callers to those domain contracts instead of reshaping the domain for a caller.
   If the user removes a feature, do not retain it as optional or built-in behavior unless they ask to keep it.
2. For a feature, identify its business logic, rules and constraints, then design and model an implementation within the existing architecture.
   Use the guidance below to evaluate the design, keeping the implementation and feature scope proportionate.
   Ask for approval before introducing a deployable service or moving data ownership across service boundaries.
3. Before implementing a new or changed public contract, name its valid inputs, transitions and outcomes in domain terms.
   Load [make-illegal-states-unrepresentable](../make-illegal-states-unrepresentable/SKILL.md) when cases require different data or operations, callers handle an expected rejection, or distinct domain concepts share a primitive and can be swapped.
   Use the signatures to express the rules before writing the implementation.
4. Implement the design using the relevant language and code-quality skills, following the existing architecture and conventions.

## Supporting guidance

### Careful Design

Before implementing a feature, think about the design first.

More often than not, using a proper design pattern or strongly
adhering to some principles can not only make implementation easier,
but also alleviate the risk of even implementing a feature in a wrong manner.

However, thinking about a design does not mean that it is correct.

Cristian's general preferences are:

- Using DDD for clarity and ease of implementation and flexibility.
- Avoid over-engineering an implementation as well asa feature scope.
- Avoid over-simplification that make the code hard to reason about.
- Avoid hand-rolling stuff instead of using already-built patterns or components.

Keep in mind that most of the code you'll have to write, you'll have to also maintain.

### Abstractions

An abstraction can take many forms, including a function, type or module.
Review it with these checks:

- **Adding a sibling:** Count existing files that must change; callers should not need changes.
- **Implementation leaks:** Search callers for checks against implementation names or types.
- **Contract compliance:** Run the same contract tests against every implementation; check for skipped or unsupported operations.
- **Invalid combinations:** Check whether public inputs allow combinations that no implementation accepts.
- **Forwarding:** Check whether removing a pass-through operation changes behavior or a boundary.
- **Unused variation:** Count implementations and callers of extension points; question variation with no current need.

Treat findings as prompts for judgment, not automatic verdicts.

#### Module boundaries

Treat modules, packages and classes as boundaries that expose abstractions.
Review their accessible names with these checks:

- **Implementation independence:** Can an internal implementation change without changing callers or the public contract?
- **Invariant protection:** Can callers bypass a rule by changing internal state or calling an internal operation?
- **Dependency direction:** Can callers use the boundary without importing internal types or files?
- **Contract exposure:** Does the public interface expose details that must change when an internal implementation changes?

When a module or package needs a public boundary, expose a deliberate API through its entry point.
In TypeScript, use explicit exports from `index.ts`.
In Python packages, expose the intended names through `__init__.py` and `__all__`.
Consumers should use that public API instead of reaching into implementation files.
Inside the boundary, import from defining files to avoid circular dependencies.

### Naming

Rules about naming stuff

- Things are named by their role in the design.
- Follow the naming conventions of the surrounding code.
- Avoid generics such as `Element`, `Type`, `Data`, `Manager`, `Helper`, `utils`
- Domain types are named after the word the domain uses, e.g. `Bid`, not `AcceptedBid`
- Avoid things like `OrderProcessor` in favor of `OrderProcessingService`.
- No abbreviations: `userIdentifier`, not `usrId`; `connectionPool`, not `cp`.
- No *magic values* - every meaningful literal must be a named constant.

**Avoid boolean parameters that switch behavior.**

In TypeScript, prefer separate operations over boolean parameters.
In Python, keyword-only boolean arguments can make a call clear when a separate operation or command object would add unnecessary structure.

```java
// Bad - the call site does not say what true does
orders.process(order, true);

// Better - each call states what it does
orders.process(order);
notifications.sendOrderConfirmation(order);
```

**Functions do only one thing.**

If you need "and" to describe it, split it.

```python
# Bad - two jobs, so the name needs "and"
def process_order_and_send_email(order: Order) -> None:
    ...

# Better - one job each, and the caller composes them
def process_order(command: ProcessOrderCommand) -> None:
    ...

def send_order_confirmation(order: Order) -> None:
    ...

# The command carries the input as data, with no flag that switches behavior
@dataclass(frozen=True)
class ProcessOrderCommand:
    order_id: OrderId
    items: list[OrderItem]

# In Python, keyword-only arguments can replace the command
def process_order(*, order_id: OrderId, items: list[OrderItem]) -> None:
    ...
```

**No comments in code.**

If code needs explanation, rename or restructure until it doesn't.

Exceptions: module-level docstrings and pragma annotations.

**Distinguish invalid calls, business outcomes, and execution failures.**

A completed operation can give a negative answer.
If the operation fails to reach an answer, propagate the failure instead of returning a negative answer.

- **Untrusted input:** Parse raw data into domain types at the boundary.
  If a withdrawal request supplies a negative amount, ask the client for a positive amount without invoking the withdrawal operation.
- **Invalid call:** Require a narrower input type if it can carry the precondition.
  If `withdraw` accepts only a `WithdrawalAmount` constructed from a positive value, callers cannot pass raw `Money` and the operation need not check positivity again.
  Treat repeated guards for the same invariant as evidence to inspect the construction path, not as reasons to drop necessary runtime checks.
- **Business outcome:** If the call is valid and a business rule can reject it, [return an outcome named in the domain's vocabulary](../make-illegal-states-unrepresentable/SKILL.md#return-expected-rejections-as-outcomes).
  Withdrawing 50 from a balance of 30 returns `InsufficientFunds`, not an exception.
- **Execution failure:** Handle infrastructure failures at the boundary responsible for the effect.
  Propagate unexpected failures, including broken internal invariants, with their cause unless the boundary can recover.
  If saving an approved withdrawal times out, preserve the timeout as the cause and do not report success.
  Do not disguise them as business outcomes, signal failure with `null`, or swallow them.

#### Example: Check appointment availability

If the query finds no open slots, offer the waitlist.
If the query times out, report that availability could not be checked.
The lookup resolves to `undefined` only if the query succeeds and finds no slot.

```typescript
type AppointmentWindow = { from: Date; until: Date };
type AppointmentSlot = { id: string; startsAt: Date };
type FindOpenSlot = (window: AppointmentWindow) => Promise<AppointmentSlot | undefined>;

type AppointmentAvailability =
  | { kind: "slot-available"; slot: AppointmentSlot }
  | { kind: "no-slots-available" };

// Avoid: use a rejected promise for both an empty result and a timeout.
async function checkAvailabilityOrThrow(
  window: AppointmentWindow,
  findOpenSlot: FindOpenSlot,
): Promise<AppointmentSlot> {
  const slot = await findOpenSlot(window);
  if (slot === undefined) {
    throw new Error("No appointment slots available");
  }
  return slot;
}

// Prefer: return the query's answer and let query failures propagate.
async function checkAvailability(
  window: AppointmentWindow,
  findOpenSlot: FindOpenSlot,
): Promise<AppointmentAvailability> {
  const slot = await findOpenSlot(window);
  return slot === undefined
    ? { kind: "no-slots-available" }
    : { kind: "slot-available", slot };
}
```

See the [withdrawal example](../make-illegal-states-unrepresentable/SKILL.md#example-withdraw-from-a-balance) for a business rule and an exhaustive caller.

### Inheritance

Overall best practice to avoid inheritance unless there is clearly a is-a relationship.
Favor composition over inheritance all time.

### Separate code from data and configuration

Keep behavior and invariants in code.
Pass case and deployment values as inputs instead of branching on names or reading ambient configuration.
Compose and validate shared and environment inputs at the entry point.
Do not turn invariants into configuration switches.

Symptoms:

- A case name, tier or country appears inside the code, not only in the data.
- The same literal, date or threshold appears in more than one function.
- An `if`/`elif` chain whose branches differ only in their values.
- Adding a case edits a function instead of adding a row.
- A parameter exists only to pick a group of preset values.
- The rule cannot be tested without setting up the real case.

```python
# Bad - the thresholds are the rule, and they are written twice
# A new tier edits both functions, and the message can drift from the routing
def required_approver(amount_cents: int) -> Role:
    if amount_cents < 100_000:
        return Role.TEAM_LEAD
    if amount_cents < 1_000_000:
        return Role.FINANCE_MANAGER
    if amount_cents < 10_000_000:
        return Role.CONTROLLER
    return Role.CFO

def approval_message(amount_cents: int) -> str:
    if amount_cents < 100_000:
        return "Team lead approval"
    if amount_cents < 1_000_000:
        return "Finance review"
    if amount_cents < 10_000_000:
        return "Controller signature"
    return "CFO signature"


# Better - the tiers are data, and the code only selects one
# A new tier adds a row, so routing and message cannot disagree
@dataclass(frozen=True)
class ApprovalTier:
    max_amount_cents: int | None
    approver: Role
    message: str

APPROVAL_TIERS = (
    ApprovalTier(max_amount_cents=100_000, approver=Role.TEAM_LEAD, message="Team lead approval"),
    ApprovalTier(max_amount_cents=1_000_000, approver=Role.FINANCE_MANAGER, message="Finance review"),
    ApprovalTier(max_amount_cents=10_000_000, approver=Role.CONTROLLER, message="Controller signature"),
    ApprovalTier(max_amount_cents=None, approver=Role.CFO, message="CFO signature"),
)

def tier_for(amount_cents: int) -> ApprovalTier:
    return next(
        tier
        for tier in APPROVAL_TIERS
        if tier.max_amount_cents is None or amount_cents < tier.max_amount_cents
    )

def approval_message(amount_cents: int) -> str:
    return tier_for(amount_cents).message
```

The example above is a common use case, whereas some use cases may not be that obvious.

```python
# Bad - the rate history lives in the code, and every reader repeats the dates
def vat_cents(order: Order) -> int:
    if order.placed_on < date(2024, 1, 1):
        return order.net_cents * 19 // 100
    return order.net_cents * 21 // 100

def invoice_note(order: Order) -> str:
    if order.placed_on < date(2024, 1, 1):
        return "VAT 19%"
    return "VAT 21%"


# Better - the rate history is data, newest first, and the code reads it once
@dataclass(frozen=True)
class VatPeriod:
    valid_from: date
    rate_percent: int

VAT_PERIODS = (
    VatPeriod(valid_from=date(2024, 1, 1), rate_percent=21),
    VatPeriod(valid_from=date(2023, 1, 1), rate_percent=19),
)

def vat_period(placed_on: date) -> VatPeriod:
    for period in VAT_PERIODS:
        if period.valid_from <= placed_on:
            return period
    raise UnknownPeriod(placed_on)

def vat_cents(order: Order) -> int:
    return order.net_cents * vat_period(order.placed_on).rate_percent // 100

def invoice_note(order: Order) -> str:
    return f"VAT {vat_period(order.placed_on).rate_percent}%"
```

### Software design

Software design organizes the code that implements system behavior to improve maintainability and speed to market.
Follow these guidelines within the system architecture.

#### Behavior

Behavior is about making code satisfy the business rules it implements.

##### Explicit behavior

An operation's inputs, conditions and outcomes express its behavioral contract.
Callers can identify the required conditions, results, effects and failures.
Hidden inputs, unstated assumptions and silent failures make behavior difficult to predict.

##### Enforced invariants

Domain rules constrain valid states and transitions.
The responsible boundaries exclude or reject invalid states and transitions.
Contradictory states, forbidden transitions and rules left to individual callers permit invalid behavior.

##### Functional core, imperative shell

Read `references/functional-core-imperative-interface.md` when designing domain logic or its boundary.

The personal default is a functional core with an imperative interface, including when using domain-driven design.
Keep domain logic as pure and immutable as practical, and apply this preference within the existing architecture.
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

##### Domain-driven design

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

##### Value objects

Represent a domain concept by its value, not an identity, and keep it immutable.
Enforce its rules when creating it so consumers can rely on those rules without repeating validation.
If a caller supplies untrusted values, use a fallible parser or factory.
Keep feedback about invalid fields at the input boundary, separate from the domain operation's outcomes.
Do not expose a construction path that bypasses the check.

```text
# Avoid: every operation takes two dates and checks their order.
reserve_room(start, end)

# Prefer: creation checks the order and the operation takes only a valid range.
parse_date_range(start, end) -> DateRange or field feedback
reserve_room(date_range: DateRange)
```
