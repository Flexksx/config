---
name: hexagonal-architecture
description: >
  Ports and adapters, dependency direction, and layer enforcement in hexagonal architecture.
  Use when designing or reviewing use cases, ports, adapters, or checks such as `lint-imports` or `depcruise` for those boundaries.
  Use even if the request only describes keeping the core independent of infrastructure.
  Do not use for choosing an architecture; use software-engineering instead.
---

# Hexagonal Architecture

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

The dependency layering and rules for the hexagonal architecture:

- **Domain:** Must not import application code, adapters, or any third-party library.
- **Application:** Must not import inbound adapters, outbound adapters, or any third-party library.

These two above must be basically pure language code, without any libraries.

- **Inbound adapters:** Must not import outbound adapters or application internals.
  Call the public use case API.
- **Outbound adapters:** Must not import inbound adapters or use case implementations.
  Depend on the outbound contracts and the types they expose.
- **Wiring:** The domain, application, and adapters must not import the wiring code.
  The wiring code can import the application and concrete adapters to assemble them.

Verify that the checks reject both adapter and third-party dependencies from the core, including dependencies introduced through a shared module.

## Ports

An inbound port exposes an application operation to its callers.
An outbound port describes a capability from the caller's perspective, so the use case depends on the capability rather than on the technology that supplies it.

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

### Function-based inbound ports in Python

If inbound ports are module-level functions rather than classes with one Protocol per port, let adapters call the public use case functions directly.
The public function is the inbound port, so it needs no separate interface just to mirror its signature.
Pass outbound dependencies as arguments typed against Protocols or callable signatures.

```python
from collections.abc import Callable
from typing import Protocol

from auction.domain import Auction, AuctionId, Bid

LoadAuction = Callable[[AuctionId], Auction]
SaveAuction = Callable[[Auction], None]


# Avoid: mirror a module-level use case with a separate inbound Protocol.
class PlaceBid(Protocol):
    def __call__(
        self, auction_id: AuctionId, bid: Bid, *, load: LoadAuction, save: SaveAuction
    ) -> None: ...


# Prefer: call the public function and inject only the outbound capabilities.
def place_bid(
    auction_id: AuctionId, bid: Bid, *, load: LoadAuction, save: SaveAuction
) -> None:
    auction = load(auction_id)
    auction.place_bid(bid)
    save(auction)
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
