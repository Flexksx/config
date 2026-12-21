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

Let callers switch on the state instead of inferring it from flags and optional fields.

## Procedure

A valid business state is a case the rules permit and a use case needs to distinguish.
For each case, name the behavior it changes: an operation becomes available, a transition leads elsewhere, or the UI presents a different action or message.
A combination of fields is not a business state just because the current type can express it.

1. **Discover the cases from callers or requirements.**
   In existing code, trace caller operations, checks, and validation.
   Group repeated checks by the decision they support and state the rule in business terms.
   For example, repeated checks for an empty row selection point to a rule: bulk actions require at least one selected row.
   If the requirements already state the rule, start there and trace the decisions each use case makes.
2. **List the cases before writing types.**
   For each case, record its name, the behavior it changes, the data and types it needs, and the transitions it allows.
   Include in-progress cases if a use case needs to distinguish them.
   If two cases have the same rules and behavior, keep them in one variant.
   See the [table selection example](#model-table-row-selection).
3. **Encode the valid cases.**
   Use a variant per exclusive state and put its data on that variant.
   Keep independent states separate.
   Derive a value if existing state determines it.
   Make each transition accept only eligible states and return the new state.

## Domain states and transitions

### Spot invalid combinations

Check these signals when tracing how callers construct and update state.

- **Related flags:** Compare the combinations they permit with the valid business states.
- **Optional fields beside a status:** Identify the fields each variant must carry or forbid.
- **Fields updated together:** Check whether another caller can update only one field or observe an invalid intermediate state.
- **Repeated guards and impossible branches:** Trace how the input was built and whether the operation can require a narrower type.
- **Placeholders:** Check whether dummy values or non-null assertions supply data that belongs only to a later state.
- **Scattered transition rules:** Move repeated eligibility checks into the operation that owns the transition.

Confirm each finding against actual callers and rules before replacing the representation.

### Parse, don't validate

Several domain exceptions in a constructor or operation are a tell: check whether its input type admits an illegal case.
If a type can rule out the case, narrow the input instead of accepting it and throwing.
If raw input needs a runtime check, parse it once into a type that guarantees the invariant.
Reject bad input at that boundary and remove downstream checks for the same rule.
Keep checks for facts the type cannot guarantee, such as stock availability at commit time.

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

In TypeScript, declare only the fields each variant needs.
Avoid optional `never` fields: they make each variant list data it does not need.
Omitting a field hides it from callers after narrowing, but does not strip extra properties from an object.
Build a fresh object at the boundary if the payload must contain only the fields you declare.

### Separate resource data from failure

A failed load exposes an error.
Only the ready state exposes resource data, and it requires that data.
Render by status instead of checking flags and payloads separately.

```typescript
type Account = { name: string };

// Avoid: these fields allow a failed load with an account or a ready load without one.
type AccountFlags = { isReady: boolean; isFailed: boolean; data?: Account; error?: Error };

// Prefer: ready requires an account, and failed requires an error.
type AccountState =
	| { status: "idle" }
	| { status: "loading" }
	| { status: "ready"; data: Account }
	| { status: "failed"; error: Error };

const accountMessage = (state: AccountState): string => {
	switch (state.status) {
		case "idle":
			return "Select an account";
		case "loading":
			return "Loading account";
		case "ready":
			return state.data.name;
		case "failed":
			return state.error.message;
	}
};
```

A refresh can fail without invalidating the last successful result.
If the UI keeps that result, keep the resource ready and model the refresh attempt separately within the ready state.
Do not put cached data on the failed resource variant or mirror a resource library's state into a local store.

### Model exclusive overlays and their activities

Check whether panels can coexist before replacing their open flags with one active overlay.
Require the selected item on the overlay variant that uses it.
Expose delete progress and errors only in the confirmation variant.

```typescript
// Avoid: both overlays can be open, and either can lack an item.
type OverlayFlags = {
	isDetailsOpen: boolean;
	isDeleteOpen: boolean;
	itemId: string | null;
	isDeleting: boolean;
};

// Prefer: the delete operation exists only inside the confirmation overlay.
type DeleteOperation = { status: "prompt" | "deleting" } | { status: "failed"; error: string };
type ActiveOverlay =
	| { kind: "none" }
	| { kind: "details"; itemId: string }
	| { kind: "confirm-delete"; itemId: string; operation: DeleteOperation };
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

// Prefer: only an enabled button exposes an action.
type ButtonCapability =
	| { kind: "hidden" }
	| { kind: "disabled" | "loading"; label: string }
	| { kind: "enabled"; label: string; onClick: () => void };
type FooterModel = { back: ButtonCapability; primary: ButtonCapability };
type CheckoutState = { step: "shipping" } | { step: "review" } | { step: "submitting" };
type CheckoutActions = { review: () => void; editShipping: () => void; submit: () => void };

const projectFooter = (state: CheckoutState, actions: CheckoutActions): FooterModel => {
	switch (state.step) {
		case "shipping":
			return {
				back: { kind: "hidden" },
				primary: { kind: "enabled", label: "Review order", onClick: actions.review },
			};
		case "review":
			return {
				back: { kind: "enabled", label: "Back", onClick: actions.editShipping },
				primary: { kind: "enabled", label: "Place order", onClick: actions.submit },
			};
		case "submitting":
			return {
				back: { kind: "disabled", label: "Back" },
				primary: { kind: "loading", label: "Placing order" },
			};
	}
};

const CapabilityButton = ({ capability }: { capability: ButtonCapability }) => {
	switch (capability.kind) {
		case "hidden":
			return null;
		case "disabled":
		case "loading":
			return <button disabled>{capability.label}</button>;
		case "enabled":
			return <button onClick={capability.onClick}>{capability.label}</button>;
	}
};
```

#### Compose a layout when the structure changes

Do not invent shared slots for controls that have no common role across states.
Keep the shell stateless and let each branch supply its own controls.
For example, let shipping supply Skip while review supplies Save draft and Continue.

```tsx
import type { ReactNode } from "react";

// Avoid: unrelated optional controls can appear together or all be missing.
type FooterOptions = { skip?: () => void; saveDraft?: () => void; continue?: () => void };

// Prefer: the shell provides the layout, and the caller composes its content.
const CheckoutShell = ({ footer, children }: { footer: ReactNode; children: ReactNode }) => (
	<>
		<main>{children}</main>
		<footer>{footer}</footer>
	</>
);

const ShippingStep = ({ skip }: { skip: () => void }) => (
	<CheckoutShell footer={<button onClick={skip}>Skip</button>}>
		<h1>Shipping</h1>
	</CheckoutShell>
);

const ReviewStep = ({
	saveDraft,
	continueCheckout,
}: {
	saveDraft: () => void;
	continueCheckout: () => void;
}) => (
	<CheckoutShell
		footer={
			<>
				<button onClick={saveDraft}>Save draft</button>
				<button onClick={continueCheckout}>Continue</button>
			</>
		}
	>
		<h1>Review</h1>
	</CheckoutShell>
);
```

### Model table row selection

The table shows a prompt when no rows are selected and enables bulk actions once the user selects at least one row.
List the valid states before writing types:

- **None selected:** No selected rows.
- **Rows selected:** At least one selected row.

Selecting the first row moves to Rows selected.
Deselecting the last row moves back to None selected.

With an array alone, the toolbar and bulk actions check its length separately.
Check once when the table reports a change, then let callers switch on the result.

```typescript
type Row = { id: string };

// Avoid: the toolbar and bulk actions each check rows.length === 0.
type TableRowSelectionState = { rows: readonly Row[] };

// Prefer: the selected case requires at least one row.
type RowSelection = { kind: "none" } | { kind: "selected"; rows: readonly [Row, ...Row[]] };

const toRowSelection = ([first, ...rest]: readonly Row[]): RowSelection => {
	if (first === undefined) {
		return { kind: "none" };
	}
	return { kind: "selected", rows: [first, ...rest] };
};

const selectionMessage = (selection: RowSelection): string => {
	switch (selection.kind) {
		case "none":
			return "Select rows to apply a bulk action";
		case "selected":
			return `${selection.rows.length} selected`;
	}
};
```

The tuple rules out an empty selection in the selected case.
If the table already owns the array, derive the union from it rather than storing both.
If callers only need a count, keep the array.
