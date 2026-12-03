# Unrepresentable States

The principle of unrepresentable states is to model code so it does not allow an invalid state or operation through the intended API.
If an invalid state cannot be expressed, each caller does not need its own check for that state.

## Explicit types and unions

The possible states of a domain object depend on the possible values of its fields.
For example, three independent boolean fields permit eight combinations, including an unpaid order that has been refunded.
Business logic receiving that object must check for combinations the domain does not allow.

Use distinct types for the valid variants, and put the data each variant requires on that variant.
A union represents the complete domain concept, while an operation accepts the specific variant it can act on and returns the resulting state.

```python
from dataclasses import dataclass
from datetime import datetime

# Avoid: eight combinations include refunded but unpaid.
@dataclass(frozen=True)
class OrderFlags:
    is_paid: bool
    is_shipped: bool
    is_refunded: bool

# Prefer: each state has the data and transitions it needs.
@dataclass(frozen=True)
class UnpaidOrder:
    id: str
    amount: int

    def pay(self, paid_at: datetime) -> "PaidOrder":
        return PaidOrder(id=self.id, amount=self.amount, paid_at=paid_at)

@dataclass(frozen=True)
class PaidOrder:
    id: str
    amount: int
    paid_at: datetime

    def ship(self, tracking_number: str) -> "ShippedOrder":
        return ShippedOrder(self.id, self.amount, self.paid_at, tracking_number)

    def refund(self, reason: str) -> "RefundedOrder":
        return RefundedOrder(self.id, self.amount, reason)

@dataclass(frozen=True)
class ShippedOrder:
    id: str
    amount: int
    paid_at: datetime
    tracking_number: str

@dataclass(frozen=True)
class RefundedOrder:
    id: str
    amount: int
    reason: str

Order = UnpaidOrder | PaidOrder | ShippedOrder | RefundedOrder

def process_refund(order: PaidOrder, reason: str, repo: OrderRepository) -> None:
    repo.save(order.refund(reason))
```

A type checker can now reject passing an unpaid order to `process_refund` without requiring that function to inspect every order state.
The variants and transitions must reflect the actual domain: if shipped orders can be refunded, model that operation too.
Keep genuinely independent dimensions independent rather than enumerating every combination.
Handle every variant explicitly when branching, and use an exhaustive check where the language supports it.

Static types do not validate external input or prevent stale state and concurrent changes at runtime.
Validate data at trust boundaries and enforce invariants where state changes are committed.

## Spotting invalid states

Inspect these signals and check the stated question against actual callers and domain rules:

- **Related flags:** Find objects with several boolean fields such as `isPaid` and `isRefunded`, `canSave`, `hasSomeCondition`.
  List their combinations and identify whether callers can construct a forbidden one.
- **Status plus optional fields:** Find a status field beside nullable or optional data, such as `status` and `error`.
  Check whether each status requires or forbids those fields, and whether the type expresses that relationship.
- **Fields updated together:** Find assignments that always set or clear several fields in sequence.
  Check whether another caller can update only one, or whether an intermediate state is observable.
- **Repeated guards:** Find functions that accept a broad type and repeatedly check its status before doing work.
  Check whether each operation could accept only the variant it handles.
- **Impossible-case handling:** Find assertions, exceptions, silent returns or default branches for combinations described as impossible.
  Trace how that input is constructed and whether the boundary can exclude it.
- **Placeholder values:** Find empty strings, dummy objects or non-null assertions used to satisfy fields before they have meaningful values.
  Check whether the fields belong only to a later state.
- **Transition rules spread across callers:** Find repeated checks before changing a status or calling an operation.
  Check whether a transition accepting the current variant can own the rule.

These signals are prompts, not proof of a defect.
Trace construction, updates and consumers before deciding that a combination is invalid: the code may rely on it during a transition or an external operation.

## Refactoring

1. List the actual valid states, their required data and the transitions the domain permits.
   Include real combinations such as retained data during a refresh, and check existing callers and persisted or external data.
2. Choose a representation that excludes invalid combinations, such as variants in a union or distinct types.
   Put state-specific data on the relevant variant and keep independent dimensions separate.
3. Narrow operation inputs to the variants they accept, and return the resulting variant from state transitions.
   Handle each variant explicitly at branching points and preserve validation at external boundaries.
4. Update constructors, transitions, callers and any serialization or storage mapping together.
   Avoid recreating contradictory fields at a downstream boundary.
5. Verify valid transitions and rejection of invalid external data with appropriate tests and type checks.
   Remove guards only when the new boundary actually makes them unnecessary, including at runtime.

## When not to use a state union

Keep independent fields independent when their combinations are meaningful, or when a union would merely enumerate a Cartesian product without enforcing an invariant.
Do not add types and transitions for a simple value or a local condition whose possible combinations are already clear and harmless.
Do not replace a library's state model or introduce a parallel copy when the existing model already expresses the behavior the application needs.
Avoid a broad refactor when the invalid combination is hypothetical or outside the task; choose a smaller boundary improvement when it solves the current problem.
Types alone cannot enforce changing facts in a database or validate untrusted data, so retain runtime checks at those boundaries.
