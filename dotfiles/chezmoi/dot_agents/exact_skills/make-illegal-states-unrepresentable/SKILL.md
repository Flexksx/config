---
name: make-illegal-states-unrepresentable
description: >
  Model valid states and transitions so public APIs exclude forbidden combinations.
  Use when designing or reviewing lifecycle states, related flags, status-dependent fields, or conditional component props.
  Use even without a named type if callers repeatedly guard against impossible cases.
  Run explicitly with `/skill:make-illegal-states-unrepresentable`.
  Do not use for module layout or architecture; use software-engineering instead.
---

# Make illegal states unrepresentable

Exclude invalid combinations through the public API instead of asking each caller to check them.
Keep runtime checks for facts the type system cannot verify.

Code that handles a modeled state should read like a series of `switch` cases.
If a caller needs an `if`/`else` chain to figure out which case applies, move those decisions into the code that constructs or transitions the state.
Check the invariants there and return a case with the data its callers need.

**Procedure for both sections:**

1. **Find the rule.** Trace the constructors, writes, and consumers of the affected state.
   State one concrete combination or transition the current API allows but the business rules or UI forbid.
   Confirm the rule against requirements and caller behavior before changing the model.
   If evidence conflicts, ask for the expected behavior.
   If no forbidden case exists, keep the simpler model.
2. **List the valid cases.** For each state, list its required and forbidden fields.
   For each transition, list its source state, trigger, runtime preconditions, and destination.
   Include states visible during an operation, not just its final result.
   Keep independent dimensions separate when their combinations are valid.
3. **Choose the smallest enforcing representation.** Derive a value if existing state determines it.
   Use variants for mutually exclusive cases, with state-specific data on the variant that needs it.
   Use a validated value when validity depends on a field's value or a relation between fields.
   Reuse an existing library model if it already enforces the rule.
4. **Protect construction and updates.** Expose transitions only from eligible states and return the resulting variant.
   Update callers and serialization mappings without reintroducing forbidden combinations inside the application.
   Validate external input when converting it to the internal model.
   If concurrent writes can invalidate a transition, enforce the rule at commit time.
5. **Verify the original counterexample.** Try the same invalid construction or operation through the changed API.
   Check normal construction and update paths, not just inline literals.
   Use the type checker for static guarantees and runtime tests for validation and transition rules.
   Check that the valid cases still work, and handle variants exhaustively when the language supports it.
   Remove a guard only if the boundary now enforces its rule.

## Domain states and transitions

### Spot invalid combinations

Check these signals when tracing how callers construct and update state.

- **Related flags:** List the combinations and check which ones the domain permits.
- **Optional fields beside a status:** Identify the fields each variant must carry or forbid.
- **Fields updated together:** Check whether another caller can update only one field or observe an invalid intermediate state.
- **Repeated guards and impossible branches:** Trace how the input was built and whether the operation can require a narrower type.
- **Placeholders:** Check whether dummy values or non-null assertions supply data that belongs only to a later state.
- **Scattered transition rules:** Move repeated eligibility checks into the operation that owns the transition.

Confirm each finding against actual callers and rules before replacing the representation.

### Use distinct variants and typed transitions

Put required data on its variant.
Accept only the eligible source variant and return the destination variant.

```python
from dataclasses import dataclass
from datetime import datetime

# Avoid: the flags allow an unpaid order to be refunded.
@dataclass(frozen=True)
class OrderFlags:
    is_paid: bool
    is_refunded: bool

# Prefer: the refund input requires the paid variant.
@dataclass(frozen=True)
class UnpaidOrder:
    order_id: str

@dataclass(frozen=True)
class PaidOrder:
    order_id: str
    paid_at: datetime

@dataclass(frozen=True)
class RefundedOrder:
    order_id: str
    reason: str

Order = UnpaidOrder | PaidOrder | RefundedOrder

def pay(order: UnpaidOrder, paid_at: datetime) -> PaidOrder:
    return PaidOrder(order_id=order.order_id, paid_at=paid_at)

def refund(order: PaidOrder, reason: str) -> RefundedOrder:
    return RefundedOrder(order_id=order.order_id, reason=reason)
```

If the domain permits refunds after shipping, add the shipped variant and accept it in the refund operation.
Avoid a union that only enumerates combinations of unrelated values.
Do not model a harmless local condition as a lifecycle.

## UI states and component contracts

Look for handlers that reset several fields together or render branches that repeat the same flag checks.
Check whether fallback rendering hides missing data that a variant should require.
Keep fallbacks for genuinely untrusted values.

### Separate resource data from failure

A failed load carries an error, not resource data.
Only the ready state carries data, and it must carry it.
Render by status instead of checking flags and payloads separately.

```typescript
type Account = { name: string };

// Avoid: these fields allow a failed load with an account or a ready load without one.
type AccountFlags = { isReady: boolean; isFailed: boolean; data?: Account; error?: Error };

// Prefer: a failed load cannot carry an account, even through an intermediate variable.
type AccountState =
  | { status: 'idle'; data?: never; error?: never }
  | { status: 'loading'; data?: never; error?: never }
  | { status: 'ready'; data: Account; error?: never }
  | { status: 'failed'; data?: never; error: Error };

const accountMessage = (state: AccountState): string => {
  switch (state.status) {
    case 'idle': return 'Select an account';
    case 'loading': return 'Loading account';
    case 'ready': return state.data.name;
    case 'failed': return state.error.message;
  }
};
```

A refresh can fail without invalidating the last successful result.
If the UI keeps that result, keep the resource ready and model the refresh attempt separately within the ready state.
Do not put cached data on the failed resource variant or mirror a resource library's state into a local store.

### Model exclusive overlays and their activities

Check whether panels can coexist before replacing their open flags with one active overlay.
Require the selected item on the overlay variant that uses it.
Nest delete progress and errors in the confirmation variant so other overlays cannot carry them.

```typescript
// Avoid: both overlays can be open, and either can lack an item.
type OverlayFlags = {
  isDetailsOpen: boolean;
  isDeleteOpen: boolean;
  itemId: string | null;
  isDeleting: boolean;
};

// Prefer: the delete operation exists only inside the confirmation overlay.
type DeleteOperation =
  | { status: 'prompt' | 'deleting'; error?: never }
  | { status: 'failed'; error: string };
type ActiveOverlay =
  | { kind: 'none'; itemId?: never; operation?: never }
  | { kind: 'details'; itemId: string; operation?: never }
  | { kind: 'confirm-delete'; itemId: string; operation: DeleteOperation };
```

Derive the spinner and error message from the confirmation's operation.
Keep overlay states independent if the UI actually allows them to coexist.

### Choose by the component's structure

Compare the UI structure across states before choosing a component contract.
If the same slots keep the same roles, project capabilities that change their behavior or visibility.
If states render fundamentally different controls or groups, share a layout shell and compose its contents per state.
Do not count visible controls: a hidden Back button still belongs to a fixed slot.

#### Project capabilities for fixed slots

A shared component can reintroduce forbidden combinations even if its parent uses a union.
Give each slot a capability instead of separate flags, labels, and callbacks.
Project the feature state to the slot values with one pure, exhaustive function.
The component renders the capability without reconstructing the feature's rules.

```tsx
// Avoid: these props allow a loading button with an active action.
type ButtonFlags = { enabled: boolean; loading: boolean; label: string; onClick: () => void };

// Prefer: only an enabled button can carry an action.
type ButtonCapability =
  | { kind: 'hidden'; label?: never; onClick?: never }
  | { kind: 'disabled' | 'loading'; label: string; onClick?: never }
  | { kind: 'enabled'; label: string; onClick: () => void };
type FooterModel = { back: ButtonCapability; primary: ButtonCapability };
type CheckoutState = { step: 'shipping' } | { step: 'review' } | { step: 'submitting' };
type CheckoutActions = { review: () => void; editShipping: () => void; submit: () => void };

const projectFooter = (state: CheckoutState, actions: CheckoutActions): FooterModel => {
  switch (state.step) {
    case 'shipping':
      return {
        back: { kind: 'hidden' },
        primary: { kind: 'enabled', label: 'Review order', onClick: actions.review },
      };
    case 'review':
      return {
        back: { kind: 'enabled', label: 'Back', onClick: actions.editShipping },
        primary: { kind: 'enabled', label: 'Place order', onClick: actions.submit },
      };
    case 'submitting':
      return {
        back: { kind: 'disabled', label: 'Back' },
        primary: { kind: 'loading', label: 'Placing order' },
      };
  }
};

const CapabilityButton = ({ capability }: { capability: ButtonCapability }) => {
  switch (capability.kind) {
    case 'hidden': return null;
    case 'disabled':
    case 'loading': return <button disabled>{capability.label}</button>;
    case 'enabled': return <button onClick={capability.onClick}>{capability.label}</button>;
  }
};
```

#### Compose a layout when the structure changes

Do not invent shared slots for controls that have no common role across states.
Keep the shell stateless and let each branch supply its own controls.
For example, let shipping supply Skip while review supplies Save draft and Continue.

```tsx
import type { ReactNode } from 'react';

// Avoid: unrelated optional controls can appear together or all be missing.
type FooterOptions = { skip?: () => void; saveDraft?: () => void; continue?: () => void };

// Prefer: the shell provides the layout, and the caller composes its content.
const CheckoutShell = ({ footer, children }: { footer: ReactNode; children: ReactNode }) => (
  <><main>{children}</main><footer>{footer}</footer></>
);

const ShippingStep = ({ skip }: { skip: () => void }) => (
  <CheckoutShell footer={<button onClick={skip}>Skip</button>}>
    <h1>Shipping</h1>
  </CheckoutShell>
);

const ReviewStep = ({ saveDraft, continueCheckout }: {
  saveDraft: () => void;
  continueCheckout: () => void;
}) => (
  <CheckoutShell footer={(
    <>
      <button onClick={saveDraft}>Save draft</button>
      <button onClick={continueCheckout}>Continue</button>
    </>
  )}>
    <h1>Review</h1>
  </CheckoutShell>
);
```

### Narrow state before passing it to a child

Find children that accept the full union but return nothing or throw for unsupported variants.
Narrow in the parent and give the child only the variant it renders.

```tsx
type Order = { status: 'unpaid'; id: string } | { status: 'paid'; id: string; paidAt: Date };

// Avoid: the parent can render this modal for an unpaid order.
const RefundModalBad = ({ order }: { order: Order }) => {
  if (order.status !== 'paid') return null;
  return <p>Paid on {order.paidAt.toDateString()}</p>;
};

// Prefer: the modal requires a paid order and the parent selects that variant.
type PaidOrder = Extract<Order, { status: 'paid' }>;
const RefundModal = ({ order }: { order: PaidOrder }) => (
  <p>Paid on {order.paidAt.toDateString()}</p>
);

const OrderActions = ({ order }: { order: Order }) => (
  order.status === 'paid' ? <RefundModal order={order} /> : null
);
```

Keep unrelated props independent when their combinations are valid.
