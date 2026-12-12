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

Use the same domain terms in conversations, code, and tests.
Use the existing term for a concept instead of inventing a synonym.
Clarify a term that has different meanings before using it in the model.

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
