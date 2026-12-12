---
name: project-structure
description: >
  Repository layout, package commands, and infrastructure configuration.
  Use when bootstrapping or reorganizing a repo, adding packages or deployment environments,
  or wiring `build`, `test`, `lint`, and `format` across packages.
  Use even without a named template or runner.
  Do not use for architecture inside a package; use `software-engineering` instead.
---

# Project structure

## Lay out the repo

Keep a single app or library at the root.
In a multi-package repo, put apps and libraries side by side in `packages/`.
Prefix closely related packages with a shared concept, such as billing.

```text
repo/
├── AGENTS.md
├── packages/
│   ├── billing-api/
│   ├── billing-client/
│   └── storefront/
├── infra/
│   ├── modules/
│   ├── shared/
│   └── environments/
│       ├── dev/
│       └── prod/
└── openapi/
```

- Keep package source, tests, and tool settings together.
  Keep workspace and shared tooling settings at the root.
- Apps wire runtimes and call libraries.
  Put a service's public API contract in a client library, without service logic or startup code.
  Add a client starter only if consumers need reusable wiring.
- Keep source API specs in `openapi/` and regenerate clients from them.
- Omit unused directories.
  Split repos only if ownership, release schedules, or access boundaries require it.

## Separate code from configuration

Keep behavior and invariants in code.
Put deployment values in configuration.
Resolve and validate inputs at the entry point, then pass them to modules.
Do not let modules read ambient variables, branch on environment names, or merge hidden defaults.
Reject missing and conflicting inputs before running the app or planning infrastructure.
Use [distinct variants](../make-illegal-states-unrepresentable/SKILL.md) for exclusive modes.

```text
# Avoid: flags and optional fields permit a private endpoint without a network.
Endpoint(public, network_id?, allowlist?)

# Prefer: each mode requires its own fields.
Endpoint = Private(network_id) | Public(allowlist)
```

## Lay out infrastructure

| Path | Contents |
| --- | --- |
| `infra/modules/` | Reusable resource definitions with explicit inputs and outputs |
| `infra/shared/` | Non-secret values each environment can import explicitly |
| `infra/environments/<name>/` | Deployment target, module calls, and environment values |

Require an explicit target for plan and apply.
Keep state and credentials separate per environment.
Commit secret references, not secret values.
Assign shared resources to an explicit deployment root, not `infra/shared/`.

## Define repo commands

Keep tool invocations in the package and task order at the root.

- **Package:** Define format, lint, test, and build in the package's own configuration.
  Run them from the package directory without the repo runner.
  Omit unsupported commands.
- **Repo:** Call package commands in dependency order.
  Document root commands in `AGENTS.md` and use the same commands locally and in CI.
  In a single-package repo, use the package commands directly.

## Choose a runner

Start with ecosystem tooling for single-language repos or simple dependency graphs: Poe for Python, pnpm, Bun, or npm scripts for JavaScript and TypeScript, and `./gradlew` for Java.
Add `just` to compose commands across tools or Moon to order tasks, select affected packages, and cache results.
Write custom orchestration only if existing runners cannot express the workflow.

## References

Use these references only with the bootstrap template.

- [Template CLI](references/template-cli.md): initialize a repo and scaffold packages.
- [Template tooling](references/template-tooling.md): wire package tasks, toolchains, and frontend wizards.
