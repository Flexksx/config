# Unrepresentable States and UI

UI logic manages state, so defining the boundaries of those states makes it easier to build, maintain and reason about.
Read the [general state modeling guidance](../../software-engineering/references/unrepresentable-states.md) for domain invariants and transitions.
Apply the same principles to UI states and preserve them at component boundaries.

## Signals to inspect

Use these signals to find candidate state boundaries, then verify the actual interactions and library behavior:

- **Multiple open flags:** Find several `is...Open` fields in one feature.
  Check whether the UI permits those panels or dialogs to be open together, and whether each needs a selected item.
- **Loading flags and payloads:** Find loading, success and error flags beside optional data or errors.
  List the combinations the UI supports, including cached data during refresh, and check whether missing or contradictory payloads can reach rendering.
- **Fields reset together:** Find handlers that set several flags, clear errors and set or clear an item ID together.
  Check whether another handler can update only part of that group and leave an invalid UI state.
- **Conditional props:** Find shared components receiving related flags, labels and callbacks from complex expressions.
  Check whether their prop type permits a loading action with an active callback, or an enabled action without one.
- **Leaf guards:** Find children that accept a full union but return nothing or throw for most variants.
  Check whether the parent can narrow the state and pass only the variant the child renders.
- **Repeated state checks:** Find the same combinations of flags or statuses in several render branches, event handlers or computed values.
  Check whether one state variant or a derived capability can express the shared rule.
- **Fallback rendering:** Find placeholder values, non-null assertions or generic error messages used when state-specific data is missing.
  Check whether the state model should require that data, while preserving a fallback for untrusted input where needed.

## Handling loading data

A resource represented by independent loading, error and ready flags can be loading and ready, or ready and in error, at the same time.
It can also require a dummy data object, or leave data optional even when the resource is ready.
Use a discriminated union so each state carries the data it needs and a branch can narrow the state before using it.

```tsx
// Avoid: flags permit contradictory combinations and do not associate errors with data.
type UserAccountFlags = {
  isLoading: boolean;
  isError: boolean;
  isReady: boolean;
  data?: UserAccountData;
};

// Prefer for a resource that does not retain data while loading or failing.
type UserAccountDataState =
  | { status: 'idle' }
  | { status: 'loading' }
  | { status: 'success'; data: UserAccountData }
  | { status: 'error'; error: Error };

const renderAccount = (state: UserAccountDataState) => {
  switch (state.status) {
    case 'idle':
      return <InitialPrompt />;
    case 'loading':
      return <Spinner />;
    case 'error':
      return <ErrorMessage message={state.error.message} />;
    case 'success':
      return <AccountDetails data={state.data} />;
  }
};
```

Model actual behavior: cached data can coexist with a refresh or a refresh error, so do not discard those valid combinations to force a simple union.
Use the state model provided by a resource library when it already represents the needed behavior, and do not mirror it into another store.

## Handling open panels and activities

Several boolean fields for a drawer, edit modal and delete confirmation permit all of them to be open at once.
A separate nullable item identifier and deleting flag also allow an overlay without an item, or a deletion when no confirmation is open.
When only one overlay can be open, represent the active overlay as a union and attach the item and operation state to the relevant variant.

```typescript
// Avoid: these independent fields permit conflicting overlays and missing item IDs.
type ItemPageFlags = {
  isViewDrawerOpen: boolean;
  isEditModalOpen: boolean;
  isDeleteConfirmOpen: boolean;
  selectedItemId: string | null;
  isDeleting: boolean;
};

// Prefer: the failed state requires an error, and other states do not carry one.
type DeleteState =
  | { status: 'prompt' }
  | { status: 'deleting' }
  | { status: 'failed'; error: string };
type ActiveOverlay =
  | { type: 'none' }
  | { type: 'view_details'; itemId: string }
  | { type: 'edit_item'; itemId: string }
  | { type: 'confirm_delete'; itemId: string; operation: DeleteState };
```

A rendering branch for `confirm_delete` can read its item ID and derive the submitting and error presentation from its operation state.
Keep overlays independent when the UI actually allows them to coexist.

## Avoid recreating flag soup at component boundaries

A feature may use a discriminated union and then pass several booleans derived from it to a shared component.
For example, a checkout footer might receive `canGoBack`, `canSubmit` and `isSubmitting`, plus a label and callbacks.
The footer's props then allow contradictory combinations again, even if the parent currently calculates them correctly.

### Project capabilities for fixed slots

Use capability projection when a shared component has fixed structural slots, such as a back button and a primary button, whose behavior varies by state.
Describe each slot with a union such as hidden, disabled, loading or enabled, and give only the enabled variant a callback.
Use one pure projection from the feature state to the component model, with an exhaustive switch over the feature variants.
The shared component renders the capability rather than reconstructing the feature's rules from booleans.

```tsx
// Avoid: the component can receive conflicting combinations.
type FooterFlags = {
  canSubmit: boolean;
  isSubmitting: boolean;
  submitLabel: string;
  onSubmit: () => void;
};

// Prefer: each capability carries only what that state needs.
type ButtonCapability =
  | { kind: 'hidden' }
  | { kind: 'disabled'; label: string }
  | { kind: 'loading'; label: string }
  | { kind: 'enabled'; label: string; onClick: () => void };
type FooterModel = { back: ButtonCapability; primary: ButtonCapability };

const projectFooter = (state: CheckoutState, dispatch: Dispatch): FooterModel => {
  switch (state.step) {
    case 'shipping':
      return {
        back: { kind: 'hidden' },
        primary: state.validation.status === 'validating'
          ? { kind: 'loading', label: 'Validating...' }
          : { kind: 'enabled', label: 'Continue', onClick: () => dispatch({ type: 'VALIDATE' }) },
      };
    case 'payment':
      return {
        back: { kind: 'enabled', label: 'Back', onClick: () => dispatch({ type: 'BACK' }) },
        primary: { kind: 'enabled', label: 'Review', onClick: () => dispatch({ type: 'REVIEW' }) },
      };
    case 'review':
      return state.submission.status === 'submitting'
        ? { back: { kind: 'disabled', label: 'Back' }, primary: { kind: 'loading', label: 'Placing order...' } }
        : {
            back: { kind: 'enabled', label: 'Back', onClick: () => dispatch({ type: 'BACK' }) },
            primary: { kind: 'enabled', label: 'Place order', onClick: () => dispatch({ type: 'SUBMIT' }) },
          };
    case 'confirmed':
      return {
        back: { kind: 'hidden' },
        primary: { kind: 'enabled', label: 'Done', onClick: () => dispatch({ type: 'CLOSE' }) },
      };
  }
};

const CapabilityButton = ({ capability }: { capability: ButtonCapability }) => {
  switch (capability.kind) {
    case 'hidden':
      return null;
    case 'disabled':
    case 'loading':
      return <button disabled>{capability.label}</button>;
    case 'enabled':
      return <button onClick={capability.onClick}>{capability.label}</button>;
  }
};

const CheckoutFooter = ({ model }: { model: FooterModel }) => {
  return <footer><CapabilityButton capability={model.back} /><CapabilityButton capability={model.primary} /></footer>;
};
```

For example, a checkout projection can hide the back button during shipping, enable it during payment, disable it while submitting an order and hide it after confirmation.
The same projection can select the primary button's label and action for each step.
Keep independent boolean props when they describe independent choices rather than mutually exclusive states.

### Compose layouts when controls differ

Use a layout shell with slots when states render fundamentally different controls, such as skip in one step and save draft plus continue in another.
A common capability model for these different structures can become more complicated than the UI it describes.
Keep the shell stateless and let each branch provide the controls valid for that variant.

```tsx
// Avoid: forcing different controls into one model with unrelated optional slots.
type FooterOptions = { skip?: () => void; saveDraft?: () => void; continue?: () => void };

// Prefer: the layout is shared, while each state composes its own controls.
const CheckoutShell = ({ header, footer, children }: {
  header: React.ReactNode;
  footer: React.ReactNode;
  children: React.ReactNode;
}) => {
  return <div><header>{header}</header><main>{children}</main><footer>{footer}</footer></div>;
};

// Inside the shipping branch:
<CheckoutShell header="Shipping" footer={<><SkipButton onClick={skipShipping} /><ContinueButton /></>}>
  <ShippingForm draft={state.draft} />
</CheckoutShell>;
```

## Narrow unions before passing them to children

A leaf component that only makes sense for one variant should accept that variant, not the entire root union.
Passing the root union permits callers to mount the component with an invalid state and forces the child to guard or silently render nothing.
Narrow the union in the parent, then pass the valid variant to the child.

```tsx
type Order =
  | { status: 'unpaid'; id: string }
  | { status: 'paid'; id: string; paidAt: Date }
  | { status: 'refunded'; id: string; reason: string };

// Avoid: the child accepts orders it cannot refund.
const RefundModalBad = ({ order }: { order: Order }) => {
  if (order.status !== 'paid') return null;
  return <p>Paid on {order.paidAt.toDateString()}</p>;
};

// Prefer: callers must narrow the order before rendering the modal.
type PaidOrder = Extract<Order, { status: 'paid' }>;
const RefundModal = ({ order, onRefund }: { order: PaidOrder; onRefund: (id: string) => void }) => {
  return <div><p>Paid on {order.paidAt.toDateString()}</p><button onClick={() => onRefund(order.id)}>Confirm refund</button></div>;
};
```
