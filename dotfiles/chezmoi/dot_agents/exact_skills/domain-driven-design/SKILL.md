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

**Common pitfalls:**

- Naming a class/method after the technical capability or the UI interaction happening.
  e.g. `subscription.setStatus(Status.CANCELED)` is a technical/CRUD concern,
  but `subscription.cancel()` is a proper business logic concern.
  Similarly, `account.subtractBalance(100)`/`account.addBalance(100)` treat the domain
  as a dumb data structure, whereas `account.withdraw(100)` and `account.deposit(100)` is semantic.

- Using synonimss, analogies or whatever other wording other than the business terms.

**Signs of iteration needed:**

- Small, generic methods like `updateUser`, `set_status`, `processData`.
  Unless a stakeholder says "I am going to *manage the order*", the code leaks mechanics.

- Programming by convention, when a business operation needs to be performed and it takes
  multiple steps, syncing different fields together separately to arrive to the desired state.
  e.g. "if the user clicks X, it updates the `is_active = false` and sets `flag_type=2` which
  we use for suspended accounts" should be just a simple `userAccount.suspend()`.

- Anemic domain models, which are an overall antipattern of DDD, because they are
  scatterring and drawing the business logic far away from the model they relate to.

## Value objects

Use a value object for a domain concept identified by its value rather than an ID, such as money or a date range.
Keep it immutable and validate its rules when it is created.
Keep domain value objects independent of storage and transport formats.

## Entities

Use an entity for a domain object that needs a stable ID across changes and can be stored and retrieved by that ID.
Keep its identity distinct from its attributes.

## Aggregates

Use an aggregate to group entities whose business constraints must be enforced together.
The aggregate root controls changes to the entities it encompasses and enforces those constraints.
Perform each operation on an aggregate in a single transaction, so its changes either all succeed or all fail.
Keep the aggregate limited to the entities needed to enforce its constraints.
