---
name: hexagonal-architecture
description: >
  Ports and adapters, dependency direction, and layer enforcement in hexagonal architecture.
  Use when designing or reviewing use cases, ports, adapters, or checks such as `lint-imports` or `depcruise` for those boundaries.
  Use even if the request only describes keeping the core independent of infrastructure.
  Do not use for choosing an architecture; use software-engineering instead.
---

# Hexagonal Architecture

Isolate business rules from transport, storage, and other external dependencies so those details can change without rewriting the domain.

## Dependency direction

Judge the architecture by its dependencies, not by its folder names or interface count.
The domain model enforces business rules without depending on use cases or infrastructure.
The application layer runs use cases, calls the domain model, and owns the contracts for the external effects it needs.
Both layers use only the standard library and project-owned code allowed by the dependency rules.
Neither layer depends on third-party libraries, directly or through shared project code.
Inbound adapters translate external input and call the application's public API.
Outbound adapters depend on and fulfill application-owned contracts.
The code that assembles the application can import both the core and concrete adapters to wire them together.

At runtime, a use case can call a database adapter through an outbound port.
In source code, the adapter depends on the port, not the other way around.

```text
# Avoid: the use case depends on PostgreSQL in source code.
PlaceBid → PostgresAuctionStore

# Prefer: both sides depend on the application-owned contract.
Source:  HTTP handler → PlaceBid → SaveAuction ← PostgresAuctionStore
Runtime: HTTP handler → PlaceBid → PostgresAuctionStore
```

**Smells:**

- A use case imports an ORM session or accepts an HTTP request object.
  The core knows a transport or storage detail.
- A domain value object inherits from a Pydantic model.
  Use Pydantic to parse the incoming payload in the adapter and enforce business invariants in a plain domain type.
- An HTTP handler calls a repository directly and bypasses the use case.
  Another entry point can now apply different rules for the same operation.
- An HTTP handler rejects bids below the minimum, but a CLI command can place them.
  Let the auction enforce the minimum and let each adapter translate the rejection into its own response.

## Enforcing boundaries

Folder names do not enforce layers.
Map each layer to the modules or packages in the project and fail CI when their dependencies violate the rules.

- **Python:** Import Linter.
- **TypeScript and JavaScript:** dependency-cruiser.
- **Java and Kotlin:** ArchUnit checks the compiled JVM classes.

Enforce these rules:

- **Domain:** Must not import application code, adapters, or any third-party library.
- **Application:** Must not import inbound adapters, outbound adapters, or any third-party library.
- **Inbound adapters:** Must not import outbound adapters or application internals.
  Call the public use case API.
- **Outbound adapters:** Must not import inbound adapters or use case implementations.
  Depend on the outbound contracts and the types they expose.
- **Wiring:** The domain, application, and adapters must not import the wiring code.
  The wiring code can import the application and concrete adapters to assemble them.

Verify that the checks reject both adapter and third-party dependencies from the core, including dependencies introduced through a shared module.

## Ports, adapters, and use cases

**Inbound (driving):** An HTTP controller, CLI handler, or message consumer translates external input and calls an inbound port.
The port exposes a business operation, not the transport that invoked it.

**Outbound (driven):** A use case calls an outbound port for a capability such as saving a user or publishing an event.
The application defines the contract in its own terms, and an adapter implements it with a database, broker, or other external system.

**Use cases:** A use case implements an inbound operation by invoking the domain and coordinating outbound effects.
The domain decides whether a change is valid; the use case handles the work around that decision.
Reuse an outbound port across use cases when they need the same capability.

**Smells:**

- Every use case gets a separate inbound interface with the same signature, even though the interface gives callers no boundary beyond the public use case API.
- A use case issues raw SQL or strings together filesystem operations to save a bid.
  Let the use case ask to append a bid to the auction's history and let the adapter decide how to store it.
- Several use cases depend on one broad port, but each needs a different subset of its operations.
  Compare their needs rather than counting methods.
  For example, placing a bid and listing auctions need not share a contract for editing and deleting auction records just because they use the same database.
- One domain imports another domain's outbound port instead of calling its public API.
  The caller bypasses the domain that owns the operation.
- A port exists only to fetch a value the inbound adapter already knows, such as a path from the request.
  Pass the value as input instead.

## Composition root

Choose concrete adapters at startup, bind them to use cases, and give inbound adapters the resulting operations.
Keep framework registration, client construction, and configuration in the wiring code, not in the use case.

### Function-based wiring in Python

A public function can serve as the inbound port without a separate Protocol.
If wiring binds outbound arguments, type the resulting callable with only the inputs the inbound adapter supplies.
Use a Protocol instead of a callable alias when callers need named parameters or a richer contract.
This example uses an in-memory outbound adapter to show the wiring without a database or web framework.

```python
from collections.abc import Callable
from dataclasses import dataclass
from functools import partial


# domain
class MissingEmail(ValueError):
    pass


@dataclass(frozen=True)
class User:
    email: str

    def __post_init__(self) -> None:
        if not self.email.strip():
            raise MissingEmail("Email must not be blank")


# application
CreateUser = Callable[[str], User]
SaveUser = Callable[[User], None]


def create_user(email: str, *, save: SaveUser) -> User:
    user = User(email)
    save(user)
    return user


# inbound adapter: translate a parsed HTTP payload
def post_user(payload: dict[str, str], *, create: CreateUser) -> dict[str, str]:
    user = create(payload["email"])
    return {"email": user.email}


# outbound adapter
def save_user(user: User, *, users: list[User]) -> None:
    users.append(user)


# Avoid: the HTTP adapter constructs or imports its own store.
# Prefer: startup supplies both adapters with their dependencies.
users: list[User] = []
wired_create: CreateUser = partial(create_user, save=partial(save_user, users=users))
handle_post_user = partial(post_user, create=wired_create)
```

## Transaction boundaries

The use case defines which changes must succeed or fail together.
The adapter handles database-specific transaction mechanics.
For cross-domain work, distinguish changes that need a shared atomic commit from changes that can happen later through an event.

For example, if every accepted bid must schedule a notification, write the bid and an outbox record in the same transaction.
An outbox publisher can send the notification after the commit without making delivery part of that transaction.

**Smells:**

- Each repository call commits independently, so a later failure leaves half a use case applied.
- A use case assumes that publishing an event makes a downstream write part of its transaction.
