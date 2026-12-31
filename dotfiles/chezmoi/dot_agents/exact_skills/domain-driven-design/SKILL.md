---
name: domain-driven-design
description: >
  Domain modeling with shared business terms, value objects, entities, and aggregates.
  Use when choosing value objects or entities, or defining an `AggregateRoot` boundary.
  Use even if the request only describes entities that must change in one transaction.
  For architecture or module layout, use software-engineering.
  Do not use for excluding invalid state combinations through types; use make-illegal-states-unrepresentable instead.
---

# Domain-Driven Design

Prefer pairing DDD with the Functional-Core-Imperative-Shell to keep the domain rules pure.

## Ubiquitous language

DDD mandates usage of ubiquitous language within the codebase and the model
to facilitate the understanding of the developers of the business process.

To establish ubiquitous language, extract the words from the users/stakeholders
about a business event in the system.

Before naming a domain type, state the distinguishing business rule and take the name from that rule.
For example, today's activities can return to planned, but past activities cannot.
Name those cases Today's Activity and Past Activity rather than naming them after an edit capability.
Keep generic names for private implementation machinery.

**Common pitfalls:**

- Naming a class/method after the technical capability or the UI interaction happening.
  e.g. `subscription.setStatus(Status.CANCELED)` is a technical/CRUD concern,
  but `subscription.cancel()` is a proper business logic concern.
  Similarly, `account.subtractBalance(100)`/`account.addBalance(100)` treat the domain
  as a dumb data structure, whereas `account.withdraw(100)` and `account.deposit(100)` is semantic.

- Using synonimss, analogies or whatever other wording other than the business terms.

**Smells:**

- Small, generic methods like `updateUser`, `set_status`, `processData`.
  Unless a stakeholder says "I am going to *manage the order*", the code leaks mechanics.

- Programming by convention, when a business operation needs to be performed and it takes
  multiple steps, syncing different fields together separately to arrive to the desired state.
  e.g. "if the user clicks X, it updates the `is_active = false` and sets `flag_type=2` which
  we use for suspended accounts" should be just a simple `userAccount.suspend()`.

- Anemic domain models leave business rules to callers instead of enforcing them in the domain.
  A Python domain module can own the rules through pure functions alongside its immutable dataclasses; the rules do not need to be methods.

## Value objects

Value objects are identity-less objects in the concept of the domain.
If an entity is an object that has to be explicitly persisted and identified,
a value object is used specifically for things that do not need that.

Some objects in the domain may tend to look like aggregate roots,
when in fact those are also value objects.
As a rule of thumb, an aggregate root has the role of aggregating entities
and value object in the scope where it is part of a single transaction.

Value objects are immutable and their main use case
is enforcing and guaranteeing business invariants.

A distinct identifier type prevents argument mix-ups; it does not prove the identifier meets a value constraint.
Use [distinct types](../make-illegal-states-unrepresentable/SKILL.md#give-distinct-concepts-distinct-types) for the former and enforce the latter at construction.

**Smells:**

- Repeated validation all over the codebase on primitive-typed fields may indicate
  the need of using a value object.

```java
import java.util.Objects;

// Avoid: other consumers of a raw total must enforce the same rule.
final class OrderWithPrimitiveTotal {
    private final int total;

    OrderWithPrimitiveTotal(int total) {
        if (total <= 0) {
            throw new IllegalArgumentException("Order total must be positive.");
        }
        this.total = total;
    }
}

// Prefer: the value object guarantees positivity for every consumer.
record PositiveValue(int value) {
    PositiveValue {
        if (value <= 0) {
            throw new IllegalArgumentException("Value must be positive.");
        }
    }
}

final class Order {
    private final PositiveValue total;

    Order(PositiveValue total) {
        this.total = total;
    }
}
```

## Entities

Use an entity for a domain object that needs a stable ID across changes and can be stored and retrieved by that ID.
Keep its identity distinct from its attributes.

## Aggregates

Use an aggregate to group entities whose business constraints must be enforced together.
The aggregate root controls changes to the entities it encompasses and enforces those constraints.
Perform each operation on an aggregate in a single transaction, so its changes either all succeed or all fail.
Keep the aggregate limited to the entities needed to enforce its constraints.
