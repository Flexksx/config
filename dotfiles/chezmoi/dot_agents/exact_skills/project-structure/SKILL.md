---
name: project-structure
description: >
  Repository layout, package commands, and infrastructure configuration.
  Use when bootstrapping or reorganizing a repo, adding packages or deployment environments,
  or wiring `lint`, `format`, `test`, `build`, and `package` commands.
  Use even without a named template or runner.
  Do not use for architecture inside a package; use `software-engineering` instead.
---

# Project structure

## Lay out the repo

Choose a layout based on product ownership and whether packages span products:

- **One standalone package:** Keep a single app or library at the repo root.
- **One product with several packages:** Use a directory named for the product and put its backend, UI, services, and internal libraries directly inside it.
- **Multiple products:** Give each product its own named directory and group its packages inside it.
  Put libraries used by multiple products at the top level, alongside product directories.
- **Flat layout with product prefixes:** If you want every package at the same directory depth, put all packages at the repo root.
  Prefix product-specific packages with their product or project slug.
  Give shared libraries their own names without a product prefix.
- **Independent packages:** Put them directly at the top level if there is no product grouping to express.

```text
# One product with several packages
billing/
├── api/
├── ui/
└── invoice-worker/

# Multiple products with a shared library
billing/
├── api/
└── ui/
storefront/
├── api/
└── ui/
money/

# Flat layout with product prefixes
billing-api/
billing-ui/
storefront-api/
storefront-ui/
money/

# Avoid: a generic wrapper hides product membership
packages/
├── billing-api/
└── billing-ui/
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

| Path                         | Contents                                                       |
| ---------------------------- | -------------------------------------------------------------- |
| `infra/modules/`             | Reusable resource definitions with explicit inputs and outputs |
| `infra/shared/`              | Non-secret values each environment can import explicitly       |
| `infra/environments/<name>/` | Deployment target, module calls, and environment values        |

Require an explicit target for plan and apply.
Keep state and credentials separate per environment.
Commit secret references, not secret values.
Assign shared resources to an explicit deployment root, not `infra/shared/`.

## Define repo commands

Define tasks in each package's package-manager or build-tool config.
Share defaults at the root and keep package-specific settings local.

- `lint`, `format`, and `test` for every package.
- `build` if the package compiles or bundles code.
- `package` if it produces a container image or other distribution artifact.

If you use `just`, each package's `justfile` calls its package-manager or build-tool commands.
Root runners call package commands in dependency order and never redefine them.
Use package commands directly in single-package repos.
Document root commands in `AGENTS.md` and use them locally and in CI.

### Operations by ecosystem

Adapt these examples to the package's tools.
Treat `tsc --noEmit` as a check, not a build.
For container distributions, `package` builds the image with the configured container tool.

| Task      | TypeScript                                                                                                        | Java                                                                                                                        | Python                                                                           |
| --------- | ----------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| `lint`    | `biome lint .` for source checks                                                                                  | Run Checkstyle on main and test sources, for example `./gradlew checkstyleMain checkstyleTest` or `./mvnw checkstyle:check` | `uv run ruff check .`                                                            |
| `format`  | `biome format --write .`                                                                                          | Apply the configured formatter, for example `./gradlew spotlessApply` or `./mvnw spotless:apply`                            | `uv run ruff format .`                                                           |
| `test`    | Run the test runner once, for example `vitest run`                                                                | `./gradlew test` or `./mvnw test`                                                                                           | `uv run pytest`                                                                  |
| `build`   | Emit JavaScript with `tsc -p tsconfig.json` using an emitting config, or produce the app bundle with `vite build` | Compile main sources with `./gradlew compileJava` or `./mvnw compile`                                                       | Omit for pure Python; compile only if needed, for example for a native extension |
| `package` | `npm pack` for an npm tarball                                                                                     | `./gradlew jar` or `./mvnw package` for a JAR; `./gradlew bootJar` for a Spring Boot executable JAR                         | `uv build` for a wheel and source distribution                                   |

## Choose a runner

Start with ecosystem tooling for single-language repos or simple dependency graphs: Poe for Python, pnpm, Bun, or npm scripts for JavaScript and TypeScript, and `./gradlew` for Java.
Add `just` to compose commands across tools or Moon to order tasks, select affected packages, and cache results.
Write custom orchestration only if existing runners cannot express the workflow.

## References

Use these references only with the bootstrap template.

- [Template CLI](references/template-cli.md): initialize a repo and scaffold packages.
- [Template tooling](references/template-tooling.md): wire package tasks, toolchains, and frontend wizards.
