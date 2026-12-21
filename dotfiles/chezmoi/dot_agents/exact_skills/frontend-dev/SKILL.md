---
name: frontend-dev
description: >
  Framework-agnostic frontend rules: derive state instead of syncing it, keep effects for external
  side effects only, and layer API resources behind queries and mutations.
  Use when editing `.vue` components, or when a bug smells like duplicated state, a watcher
  writing state, or a computed value that goes stale.
  Use when organizing API resources or deciding which resource modules UI code may import.
  Use it even for a one-line fix inside a component.
  Do not use for Svelte 5 runes, snippets or SvelteKit routing; use `svelte-dev` instead.
  Do not use for visual design or layout choices.
---

# Web Frontend Development

This skill covers frontend development principles and reactivity patterns.

Use [make-illegal-states-unrepresentable](../make-illegal-states-unrepresentable/SKILL.md) when modeling UI state or component props with dependent fields.

## General Coding Standards

Use `index.ts` as an explicit public entry point when a module needs a boundary.
Export only the functions, types, and classes that consumers should use.
Within the module, import from the defining files to avoid circular dependencies.

---

## Reactivity

Reactivity means the UI updates automatically when state changes.
Think of it as a directed graph: state flows one way into derived values, which flow into the UI.
Derive dependent fields instead of storing combinations that can disagree.
Keep independent fields separate unless the UI forbids a combination.

**Core principle: derive, don't sync.**
If a value can be computed from other state, it must be computed — not stored separately and kept in sync via effects.
Effects are for external side effects only (logging, DOM APIs, subscriptions).
Using an effect to update another piece of state is almost always wrong.

### State → Derived State (correct)

```text
state ──► derived ──► UI
```

### State → Effect → State (avoid)

```text
state ──► effect ──► other state ──► UI   ← broken chain, race-prone
```

### Mistake 1: Using effects for derived values

**Vue:**

```typescript
// Bad
const watchedUser = ref<User | null>(null);
const storedRole = ref<string | undefined>();
watch(watchedUser, (user) => { storedRole.value = user?.role; });

// Good
const user = ref<User | null>(null);
const userRole = computed(() => user.value?.role);
```

**Svelte:**

```typescript
// Bad
let watchedUser = $state<User | null>(null);
let storedRole = $state<string | undefined>();
$effect(() => { storedRole = watchedUser?.role; });

// Good
let user = $state<User | null>(null);
let userRole = $derived(user?.role);
```

### Mistake 2: Circular dependencies

A circular dependency occurs when A depends on B and B depends on A.
It creates an infinite update loop.
The fix is always the same: identify the single source of truth and derive everything else from it.

**Vue:**

```typescript
// Bad — two refs updating each other via watchers
const watchedCount = ref(0);
watch(watchedCount, (val) => { watchedCount.value = val + 1; });

// Good — one source, one derived value
const count = ref(0);
const displayCount = computed(() => count.value + 1);
```

**Svelte:**

```typescript
// Bad — effect reads and writes the same state
let price = $state(10);
let tax = $state(1);
$effect(() => { price = price + tax; });

// Good — one-way dependency chain
let basePrice = $state(10);
let taxRate = $state(0.1);
let totalPrice = $derived(basePrice * (1 + taxRate));
```

## Render by case

The code that draws components should almost always read like a series of `switch` cases.
If it needs an `if`/`else` chain to decide which components to draw, move those decisions into the business logic or the checks that establish valid UI state.
Presentation takes the resulting state and draws its case.

## Handling data and Resources

Follow the design principles and workflow in [software-engineering](../software-engineering/SKILL.md) when designing frontend code.
Inspect the existing architecture and place business rules, UI state and external effects within their respective boundaries.
Keep each layer responsible for its own data and resources, and follow the existing architecture rather than adding layers without need.

Keep in mind that frameworks like Vue and Svelte are really close to a MVVM architecture.
The `<script>` tag is responsible for the view model and the `<template>` tag is responsible for the view.
It is important to keep in mind the philosophy of the MVVM pattern, that says that the UI is a function of state, f(S) = UI.
The code should be declarative and clear to understand.

Also, many frontend frameworks benefit from tree shaking, which is also facilitated by the use of clear separation of concerns.

Typical layers for a frontend application are:

* Endpoints - send HTTP requests and return response data.
* Queries/mutations - coordinate API calls and manage caching, loading states, and invalidation.
* Stores/Contexts - responsible for managing complex UI state that spans across multiple components.
* UI Components - pure View-Model and View UI code.

### API resource layout and imports

Group API resources under a dedicated directory in each UI package.
Follow the project's naming convention, such as `api/`, `external/`, or `resources/`.
Give each resource its own named directory, such as `api/reports/` or `resources/orders/`.

Keep these responsibilities separate within each resource:

* `models.ts` or `schemas.ts` defines request and response shapes using TypeScript interfaces, type aliases, or schemas such as Zod for runtime validation.
* `endpoints.ts` sends requests with Axios or Fetch, validates responses if needed, and returns typed data rather than HTTP client response objects.
  Keep query caching and invalidation out of this file.
* `queries.ts` handles reads, query keys, and caching.
* `mutations.ts` handles writes or other server-side effects and invalidates affected queries.
* `transforms.ts` contains pure data conversions and never calls endpoints.

Add only the modules the resource needs.
Use the resource's `index.ts` to explicitly export its public queries, mutations, transforms, and models or schemas.
Components, stores, and other consumers must use that public API.
Only the resource's own query and mutation modules may import or call its endpoints.
Never re-export endpoints from the resource entry point or reach them through a deep import.

If the project uses Dependency Cruiser, add a forbidden dependency rule for imports into `endpoints.ts` from outside the same resource's query and mutation modules.
Apply the same boundary even without Dependency Cruiser.

### API network layer

For example, keep request and response types separate from HTTP calls in `api/books/`:

```typescript
// models.ts
export interface CreateBookRequest {
  title: string;
  author: string;
}

export interface Book {
  id: string;
  title: string;
  author: string;
}
```

```typescript
// endpoints.ts
import axios from 'axios';
import type { Book, CreateBookRequest } from './models';

const get = async (id: string) => {
  const response = await axios.get<Book>(`/api/books/${id}`);
  return response.data;
};

const post = async (data: CreateBookRequest) => {
  const response = await axios.post<Book>('/api/books', data);
  return response.data;
};

export const BookEndpoints = { get, post };
```

### Queries and mutations with TanStack Query

TanStack Query adds caching, invalidation, and request state above the HTTP layer.

When queries and mutations share cache keys, keep them in a private `queryKeys.ts` file.

```typescript
// queryKeys.ts
export const queryKeys = {
  all: ['books'] as const,
  book: (id: string) => ['books', id] as const,
};
```

```typescript
// queries.ts
import { useQuery } from '@tanstack/vue-query';
import { type MaybeRefOrGetter, toValue, computed } from 'vue';
import { BookEndpoints } from './endpoints';
import { queryKeys } from './queryKeys';

export const useBook = (bookId: MaybeRefOrGetter<string>) => {
  return useQuery({
    queryKey: computed(() => queryKeys.book(toValue(bookId))),
    queryFn: ({ queryKey: [, id] }) => BookEndpoints.get(id),
  });
};
```

Expose the query, mutation, and types through the resource entry point:

```typescript
// index.ts
export { useBook } from './queries';
export { useCreateBook } from './mutations';
export type { Book, CreateBookRequest } from './models';

// Avoid: this exposes transport to consumers.
// export { BookEndpoints } from './endpoints';
```

Import the query from the resource directory and keep its result together so Vue can narrow it as a discriminated union.
An initial load error has no book; a refetch error can coexist with a previously loaded book.
Handle those cases separately rather than hiding cached data whenever a request fails.

```vue
<script setup lang="ts">
import { reactive, ref } from 'vue';
import { useBook } from './api/books';

const bookId = ref('123');
const bookQuery = reactive(useBook(bookId));
</script>

<template>
  <main>
    <select v-model="bookId" aria-label="Book">
      <option value="123">Book 123</option>
      <option value="124">Book 124</option>
    </select>

    <p v-if="bookQuery.isPending">Waiting for book data...</p>
    <p v-else-if="bookQuery.isLoadingError">{{ bookQuery.error.message }}</p>
    <article v-else>
      <h1>{{ bookQuery.data.title }}</h1>
      <p>Author: {{ bookQuery.data.author }}</p>
      <p v-if="bookQuery.isRefetchError">Refresh failed: {{ bookQuery.error.message }}</p>
    </article>
  </main>
</template>
```

The mutation calls the endpoint and invalidates queries under the resource's cache key prefix.

```typescript
// mutations.ts
import { useMutation, useQueryClient } from '@tanstack/vue-query';
import { BookEndpoints } from './endpoints';
import type { CreateBookRequest } from './models';
import { queryKeys } from './queryKeys';

export const useCreateBook = () => {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: (newBook: CreateBookRequest) => BookEndpoints.post(newBook),
    onSuccess: () => {
      return queryClient.invalidateQueries({ queryKey: queryKeys.all });
    },
  });
};
```

Import the mutation from the same resource entry point and branch on its status.
Disable submission while pending and also guard the submit handler, since disabled controls do not constrain every caller.

```vue
<script setup lang="ts">
import { reactive } from 'vue';
import { useCreateBook } from './api/books';

const form = reactive({
  title: '',
  author: ''
});

const creation = reactive(useCreateBook());

const handleSubmit = () => {
  if (creation.status === 'pending') return;

  creation.mutate({ ...form }, {
    onSuccess: () => {
      form.title = '';
      form.author = '';
      alert('Book created successfully');
    }
  });
};
</script>

<template>
  <form @submit.prevent="handleSubmit">
    <fieldset :disabled="creation.status === 'pending'">
      <input v-model="form.title" placeholder="Title" />
      <input v-model="form.author" placeholder="Author" />

      <button type="submit">
        {{ creation.status === 'pending' ? 'Saving...' : 'Create Book' }}
      </button>
    </fieldset>

    <p v-if="creation.status === 'error'" class="error">{{ creation.error.message }}</p>
  </form>
</template>
```

**Differences between `queries.ts` and `mutations.ts`**

`queries.ts`:

* reads data from a source
* declarative, runs on mount or key change
* cached by key
* retires by default

`mutations.ts`:

* changes or writes data
* imperative, calls mutate()
* not cached, modified state
* not retired by default

**State management boundary:**
Do not mirror TanStack Query data into local `ref` or `$state` variables.
Access the data object directly from the hook to maintain a single source of truth.

**Handle pending and error cases explicitly.**
Reuse the library's result union rather than copying its flags, data, and errors into separate state.
If the UI needs a different state model, derive it from the library result and put each payload on its corresponding variant.

**TypeScript Strictness**
Type all mutation payloads and query results with the resource's models or schemas.
Use Zod or another runtime schema when you need to validate the response; TypeScript types alone cannot validate HTTP data.

### Frontend Domain Layer

When developing backends, it is a good practice to use a layered architecture.
Typically it looks like this: repository -> service -> controller -> router -> handler
Where the repository is responsible for DB logic, the service for business logic and so on.

The REST layer would be responsible for handling HTTP requests and responses, mapping them to the domain layer.
Besides that, usually each layer has its own DTOs and interfaces that help separation and use mappers.

Frontend does not usually follow the same structure.

**Using classes in frontend code should be for handling state or complex logic**
Usually websites just present data fetched from the backend.
There is no point of writing a separate domain layer that is mapping the API network layer to the frontend domain layer,
unless the logic is complex and requires a lot of state management.

Classes in UI code should be used mainly for state management.
For methods that are utilitarian (e.g. `getDisplayName` or `getPrettifiedName`), they should be placed in a separate file or module.
Example:

```typescript
// Just write a simple function in a separate file or module

// api/bookings/transforms.ts
type Booking = { firstName: string; lastName: string };

const getDisplayName = (booking: Booking) => {
  return `${booking.firstName} ${booking.lastName}`;
};

// Having a class for simple methods is expensive maintenance
class BookingDisplay {
  constructor(private firstName: string, private lastName: string){}

  public getFirstName() {
    return this.firstName;
  }

  public getLastName() {
    return this.lastName;
  }

  public getDisplayName() {
    return `${this.firstName} ${this.lastName}`;
  }
}
```

**Use classes for context management and state**
While simple utility functions are preferred for data transformation,
Classes are the optimal tool for managing complex,
shared state or encapsulating logic that requires internal private state.

In Svelte 5 and Vue 3, classes allow you to group related $state or ref properties with the methods that mutate them.
This is particularly powerful when passed through Context to avoid prop-drilling.

```typescript
// BookSelectionStore.ts
import { SvelteSet } from 'svelte/reactivity';

export class BookSelectionStore {
  readonly #selectedIds = new SvelteSet<string>();

  // Derived state
  get count() {
    return this.#selectedIds.size;
  }

  // Methods (Actions)
  toggle(id: string) {
    if (this.#selectedIds.has(id)) {
      this.#selectedIds.delete(id);
    } else {
      this.#selectedIds.add(id);
    }
  }

  isSelected(id: string) {
    return this.#selectedIds.has(id);
  }
}
```

In Svelte, use a typed context pair.
The provider supplies a store instance, and a consumer outside the provider fails explicitly instead of receiving an absent store typed as present.

```typescript
import { createContext } from 'svelte';
import type { BookSelectionStore } from './BookSelectionStore';

export const [useBookStore, setBookStore] = createContext<BookSelectionStore>();
```

* Use private `#field`s for state and expose only necessary getters and setters
* CRITICALLY forbidden to use `onMount` or `onDestroy` inside class logic
* Instantiate the store once per provider and share it via `createContext` (Svelte) or `provide/inject` (Vue).
  With Vue, check for a missing provider at the injection boundary.

---

## References

Use these references for framework-specific examples and documentation:

* [Svelte reactivity examples](references/svelte-reactivity-examples.md) — runes decision matrix, `$state`, `$derived`, `$derived` reassignment behavior, `$effect`, `$effect.pre`, `$state.raw` vs `$state` performance guidance, anti-patterns
* [Svelte common mistakes](references/svelte-common-mistakes.md) — top 10 Svelte 5 anti-patterns with wrong/right examples: `$effect` for derived state, effects instead of event handlers, syncing linked values via effects, optional chaining breaking dependency tracking, infinite loops, DOM sync with `@attach`, runes inside functions, deep reactivity behavior, TypeScript prop typing mistakes
* [Vue reactivity examples](references/vue-reactivity-examples.md) — `ref`, `computed`, `watch`, `watchEffect`, anti-patterns
