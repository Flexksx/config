---
name: python-dev
description: >
  Python standards: uv, Ruff, ty, pytest, dataclasses for domain values, and module-level
  functions for business operations.
  Use when editing `.py` files or a `pyproject.toml`, reviewing methods on Python dataclasses,
  or choosing between NewType, a dataclass, a function, and a class in Python.
  Use for Python scripts, packages, and refactors, including one-line changes.
  Do not use for design decisions that outlive the language; use `software-engineering` instead.
---

# Python Development

## Tooling Defaults

| Concern          | Tool                  |
| ---------------- | --------------------- |
| Package manager  | `uv` (not pip/poetry) |
| Linter/formatter | `ruff`                |
| Type checker     | `ty`                  |
| Testing          | `pytest`              |
| Env isolation    | `uv venv` or `uv run` |

## Explicitness Over Implicit Behavior

Everything must be explicit.
No hidden control flow, magic values, or global dependencies.
Dependencies are passed as arguments; data flow is visible at the call site.

## Pythonic Design

Use modules as namespaces for business operations.
Keep domain types, invariants, and decisions together in the domain layer so callers do not need to implement the rules themselves.
Domain operations must be pure: take explicit inputs, avoid I/O and ambient state, and return new values instead of mutating the domain model.

### Choose the construct by its role

1. **Static distinction:** Use `NewType` when callers could swap distinct concepts backed by the same primitive.
   It does not wrap or validate the value at runtime.
2. **Domain value or snapshot:** Use a dataclass for named fields or construction invariants.
   Prefer `frozen=True, slots=True` for new domain dataclasses.
   Check construction invariants in `__post_init__` and use immutable field values, such as tuples instead of lists.
   Freezing prevents field reassignment, not mutation of nested objects; slots control attribute storage, not validity.
3. **Collection behavior:** Use a built-in collection unless the domain needs a distinct interface or invariant.
   Add only the protocol methods the wrapper actually supports, such as `__iter__` for iteration or `__contains__` for membership.
4. **Dependency or resource:** Use `Callable` for a single operation with a simple signature and `Protocol` for a richer contract.
   Use a concrete class when the implementation owns per-instance configuration, mutable state, or a resource lifecycle.
5. **Business operation:** Use a module-level function even if the operation only takes one dataclass instance and returns another.
   Do not put general-purpose business operations on dataclasses as instance, class, or static methods.
   Construction hooks and methods implementing the type's Python protocols belong on the type.

### Brand example

The brand dataclass enforces a nonblank name.
The domain module decides whether another brand already uses the proposed name and returns a named rejection if it does.
The caller supplies the other names and persists the accepted result; neither the dataclass nor the domain function loads or saves anything.

```python
from dataclasses import dataclass, replace
from typing import NewType

BrandId = NewType("BrandId", str)


@dataclass(frozen=True, slots=True)
class Brand:
    brand_id: BrandId
    name: str

    def __post_init__(self) -> None:
        if not self.name.strip():
            raise ValueError("Brand name must not be blank")


@dataclass(frozen=True, slots=True)
class BrandNameTaken:
    name: str


# Avoid: brand.rename(name) or BrandService().rename(brand, name).
# Prefer: expose rename as a function in the brands domain module.
def rename(
    brand: Brand, name: str, *, other_brand_names: frozenset[str]
) -> Brand | BrandNameTaken:
    renamed_brand = replace(brand, name=name)
    if renamed_brand.name in other_brand_names:
        return BrandNameTaken(name=renamed_brand.name)
    return renamed_brand
```

If the name must remain unique under concurrent writes, enforce uniqueness when saving too.

## Self-Documenting Code

Code is self-explanatory through naming, types, and structure.
Do not add comments to explain code.
Rename or restructure the code instead.
The only exceptions are module-level docstrings and pragmas (`# noqa`, `# type: ignore`) with inline explanations.

## Code Quality Rules

### Type Hints

Mandatory on all function signatures:

```python
def process(items: list[str], limit: int = 10) -> dict[str, int]:
    ...
```

and variables:

```python
multiplier: int = 10
item_names: list[str] = []
```

### Exception Handling

Catch specific, named exceptions; never catch bare `except` or swallow silently.
Preserve the cause when translating an exception.
Use a [named return variant](../make-illegal-states-unrepresentable/SKILL.md#return-expected-rejections-as-outcomes) for expected business rejections.

```python
try:
    result = fetch_data(url)
except ConnectionError as e:
    logger.error("Failed to connect to %s: %s", url, e)
    raise
except TimeoutError as e:
    logger.error("Request timeout for %s: %s", url, e)
    raise
```

### Structured Data

Use dataclasses or Pydantic models instead of plain dicts.
Use Pydantic when validation or serialization is needed (API payloads, config files).

```python
from dataclasses import dataclass

@dataclass(frozen=True, kw_only=True)
class Config:
    host: str
    port: int = 8080
```

You may use plain dicts or lists as means for algorithm implementation,
like for a hashmap or some index, where a cheap primitive lookup offers more than an abstraction.

### Anti-Patterns to Avoid

**Imports**: Use explicit imports, never `import *`.

**Global Mutable State**: Pass dependencies as arguments instead of accessing global state.

**String Formatting**: Use f-strings, not `%` or `.format()`.

```python
# Good
message: str = f"User {name} logged in at {timestamp}"
# Bad
message: str = "User %s logged in at %s" % (name, timestamp)
```

**Observability**: Use the `logging` module, not `print()`.

**Mutable Default Arguments**:
Defaults are evaluated once at function definition.
Use `None` and construct inside.

```python
def add(item: str, items: list[str] | None = None) -> list[str]:
    if items is None:
        items = []
    items.append(item)
    return items
```

**Filesystem**:
Use `pathlib.Path` instead of `os.path` for all operations.

**Comprehensions**:
Use comprehensions when transforming collections.

```python
# Good: declarative, intent is clear
result: list[int] = [x * 2 for x in items if x > 0]

# Bad: imperative, more steps
result: list[int] = []
for x in items:
    if x > 0:
        result.append(x * 2)
```

**Iteration**:
Use `enumerate` and `zip` instead of index arithmetic.

```python
for idx, item in enumerate(items):     # better than range(len(items))
for name, score in zip(names, scores): # better than manual indexing
```

**Resources**:
Use `with` for any resource needing cleanup — files, DB connections, locks.
Ensures cleanup even if an exception occurs.

**Caching**:
Use `functools.lru_cache` or `functools.cache` for pure functions called repeatedly with the same arguments.

### Async Code

Use `asyncio` + `async/await`.
For FastAPI: inject dependencies via `Depends`, use `async def` for I/O-bound route handlers.

## References

[Project Bootstrap](references/python-project-bootstrap.md) — init, structure, `pyproject.toml` (new projects)

[Testing Standards](references/python-testing.md) — naming, fixtures, parametrize, mocking (when writing tests)
