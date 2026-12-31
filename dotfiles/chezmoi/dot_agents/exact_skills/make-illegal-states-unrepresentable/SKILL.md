---
name: make-illegal-states-unrepresentable
description: >
  Type-driven modeling for states, transitions and operation outcomes so public APIs exclude forbidden combinations.
  Use when designing or reviewing lifecycle states, related flags, status-dependent fields, conditional component props,
  expected business rejections, or distinct domain concepts sharing a primitive.
  Use even without a named type if callers repeatedly guard against impossible cases.
  Run explicitly with `/skill:make-illegal-states-unrepresentable`.
  Do not use for module layout or architecture; use software-engineering instead.
---

# Make illegal states unrepresentable

Use the public API to rule out invalid combinations.
Keep a runtime check if the type cannot prove the rule holds.

Let callers switch on the state instead of inferring it from flags and optional fields.

## Procedure

The business rules must permit the case.
At least one use case must distinguish it from other cases.

### 1. Find the business rule

Start from caller behavior, not the current type.

- **Determine:** Name the decision.
- **Look for:** Find repeated checks in operations, guards, or input checks.
  Look for an explicit rule in the requirements.
  Use the [code-investigation skill](../code-investigation/SKILL.md#choose-the-search-by-the-clue) to find callers and guards.
- **Method:** For each check, name the action it permits or blocks.
  If you start from a requirement, name the use cases subject to it.
  Separate business rules from checks for malformed input.
- **Artifact:** Write one sentence per rule and cite a caller or requirement.
  Example rule: Bulk actions require at least one selected row.
  Example evidence: The toolbar and the bulk action handler both check for an empty selection.
- **Pass:** The evidence supports the rule.
  If callers disagree and the requirements do not settle it, ask for the expected behavior before listing cases.

### 2. List the valid cases

Name the cases in business terms before writing types.

- **Determine:** List the permitted cases and name the decision behind each distinction.
- **Look for:** Compare allowed actions, required data, next states, and visible UI behavior.
  Include in-progress cases when callers behave differently during an operation.
- **Method:** Walk each use case from its starting state through its actions and outcomes.
  Group cases with the same rules and behavior.
  Group facts that can coexist in a record or tuple (product type).
  Use a union (sum type) for mutually exclusive cases.
  Keep independent dimensions separate instead of listing every combination of fields.
- **Artifact:** Record one entry per case: business name, required data and types, caller behavior, and allowed transitions.
  For each transition, list its trigger, preconditions, and destination.
- **Pass:** Each case changes at least one caller's behavior, and the list covers every distinct behavior in scope.

### 3. Encode and check the contract

Reuse an existing type if it already enforces the rule.

- **Determine:** Decide for each rule: can the contract enforce it, or does it need a runtime check?
- **Look for:** Can callers omit required data, invoke a transition from an ineligible state, or repeat a check for a modeled rule?
- **Method:** Derive state from existing data when possible.
  Use variants for mutually exclusive cases.
  Put each case's required data on its variant.
  Read the construction and transition signatures, then trace callers from construction to use.
  If a runtime check establishes eligibility, carry the narrower type into the domain transition instead of unwrapping it at the use-case boundary.
- **Artifact:** Record the types and signatures.
  For each rule, cite a call site or a compiler check as evidence.
  For each runtime check, record the fact to verify and the code responsible.
- **Pass:** The contract requires each case's data and restricts transitions to eligible states.
  Callers handle closed variants exhaustively without repeating the modeled checks.
  Run the project's type checker or compiler on affected callers.
  For a new static guarantee, verify a representative forbidden call or omitted case fails the check, without leaving broken code in the project.
  When a use case delegates to a domain transition, verify a forbidden input fails at both entry points.
  Runtime checks stay with the boundary or domain operation that has the facts to enforce them.

The [table selection example](#model-table-row-selection) traces a rule from callers to the contract.

## Domain states and transitions

### Spot invalid combinations

Trace state creation and updates.
Look for these signals.

- **Related flags:** Compare the allowed flag combinations with the valid business states.
- **Optional fields beside a status:** List the required and forbidden fields per variant.
- **Fields updated together:** Can a caller update one field in isolation or see an invalid intermediate state?
- **Repeated guards and impossible branches:** Find the input's source.
  Check if the operation can require a narrower type.
- **Placeholders:** Check if dummy values or non-null assertions supply data too early.
- **Scattered transition rules:** Check eligibility once in the transition operation.

Confirm each finding against actual callers and rules before replacing the representation.

### Parse, don't validate

When a guard checks a precondition already known to the caller, narrow the signature if the type can carry that fact.
Parse untrusted inputs once at the entry point that accepts them, including requests, messages and stored records.
Return a type that carries the guarantee, not a boolean that leaves the caller holding raw input.
If the caller handles bad input as an expected case, return either the parsed value or feedback about the input.
Do not turn parser feedback into a domain outcome.
Keep the creation check in the parser or value object's construction path, and do not repeat it in operations that already accept the valid type.
Do not use a cast or a brand to claim an invariant before checking it.
Keep runtime checks for facts the type cannot prove, such as the current balance or stock availability at commit time.

### Give distinct concepts distinct types

When two domain concepts share a primitive and callers can swap them, give each concept a distinct type.
For example, a user ID and an item ID should not be interchangeable at an ownership transfer call.
Use Python `NewType`, a TypeScript brand, or separate Java record wrappers.
Python `NewType` and TypeScript brands distinguish concepts to the type checker but do not validate values at runtime.
If the concept has a value constraint, enforce it in a parser or value object at construction.
Keep primitives for values with no relevant domain distinction.

### Return expected rejections as outcomes

Distinguish an impossible call from a valid call with a negative business outcome.
Only a pending request can be approved, so approval takes the pending variant.
Withdrawing a valid amount is a valid call, even when the balance is too low to cover it.
The withdrawal still needs a runtime check because eligibility depends on the amount and the current balance.

Name each alternative using the domain's existing vocabulary.
Describe the business fact or state the caller acts on, not a validation check or an exception renamed as a return value.
Give each alternative only the data its callers need.

- A withdrawal can return an updated `Balance` or `InsufficientFunds` with the available and requested amounts.
- A lookup can return `UserFound` or `UserNotFound` once the query completes.
  A database timeout means the lookup could not answer, not that the user is absent.
  See [the appointment availability example](../software-engineering/SKILL.md#example-check-appointment-availability) for the distinction in TypeScript.
- Use `FailedWithdrawal` if the business tracks it as a distinct outcome of an initiated withdrawal.
  Do not use it as a catch-all for unrelated business outcomes or system failures.

Use a closed return type and make callers [handle its variants exhaustively](#check-every-case-of-a-closed-type).
Do not throw `InsufficientFundsException`, return a generic `DomainError`, or encode the cases as a success flag alongside optional fields.
The boundary translates outcomes into responses and handles execution failures separately.
Return the success value directly if there is no expected alternative.

#### Example: Withdraw from a balance

In Java 21, the operation takes an already parsed `WithdrawalAmount` and returns a closed set of outcomes.
The shell saves the updated balance before it reports success.

```java
sealed interface WithdrawalOutcome permits WithdrawalApproved, InsufficientFunds {}

record WithdrawalApproved(Balance updatedBalance) implements WithdrawalOutcome {}
record InsufficientFunds(Money available, WithdrawalAmount requested) implements WithdrawalOutcome {}

class Withdrawals {
    // Avoid: expected business outcome escapes the return type.
    static Balance withdrawOrThrow(Balance balance, WithdrawalAmount amount)
            throws InsufficientFundsException {
        if (!balance.covers(amount)) {
            throw new InsufficientFundsException();
        }
        return balance.debit(amount);
    }

    // Prefer: the signature exposes both business outcomes.
    static WithdrawalOutcome withdraw(Balance balance, WithdrawalAmount amount) {
        if (!balance.covers(amount)) {
            return new InsufficientFunds(balance.available(), amount);
        }
        return new WithdrawalApproved(balance.debit(amount));
    }
}

class WithdrawalHandler {
    static WithdrawalResponse handle(WithdrawalOutcome outcome, BalanceRepository balances) {
        return switch (outcome) {
            case WithdrawalApproved approval -> {
                balances.save(approval.updatedBalance());
                yield WithdrawalResponse.confirmed(approval.updatedBalance());
            }
            case InsufficientFunds rejection ->
                WithdrawalResponse.insufficientFunds(rejection.available(), rejection.requested());
        };
    }
}
```

A failed save propagates as an execution failure rather than returning `InsufficientFunds`.
Adding another outcome makes the switch fail to compile until the caller handles it.

### Check every case of a closed type

Make the type checker reject a dispatch when it omits a variant of a closed type.
Do not add a catch-all that silently handles future cases.

- **Python 3.11+:** Narrow a union with `match` or `isinstance` and pass the remaining value to `typing.assert_never`.
- **TypeScript:** Switch on the discriminant and assign the remaining value to a variable of type `never` or pass it to a function that accepts `never`.
- **Java 21+:** Switch over an enum or sealed hierarchy with a switch expression and no `default`.

Use an explicit fallback for an intentionally open input, or parse it into a closed type before dispatch.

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
Keep unrelated values separate instead of listing their combinations in a union.
Do not model a harmless local condition as a lifecycle.

## UI states and component contracts

Look for joint field resets in handlers and repeated flag checks in render branches.
Check fallback branches for missing required data.
Keep fallbacks for genuinely untrusted values.

In TypeScript, keep each variant's fields specific to its case.
Skip optional never fields.
After narrowing, callers cannot access omitted fields through the variant type.
The object may still contain extra properties at runtime.
If the payload must exclude extra properties, build a fresh object at the boundary.

### Separate resource data from failure

A failed load exposes an error.
The ready state alone requires and exposes resource data.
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
If the UI keeps the last result, keep the resource ready.
Track the refresh separately within the ready state.
Do not put cached data on the failed resource variant or mirror a resource library's state into a local store.

### Model exclusive overlays and their activities

Replace open flags with one active overlay only if the panels cannot coexist.
Require the selected item only on overlays with item-specific content.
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
If the slots keep their roles, derive each slot's visibility and behavior from the state.
If states render different controls or groups, share the layout and let each state supply its contents.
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

Share a slot only if its controls serve the same role across states.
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

The table shows a prompt if the user has not selected any rows.
It enables bulk actions once the user selects a row.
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

Check the contract at both ends: the converter distinguishes an empty array from a non-empty one, and the message switches on the result without checking the length again.
The selected variant requires at least one row.
If the table already owns the array, derive the union from it rather than storing both.
If callers only need a count, keep the array.
