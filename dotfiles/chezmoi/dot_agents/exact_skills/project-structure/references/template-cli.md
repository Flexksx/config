# Bootstrap template CLI

## Initialize a repo

Run `./init` only in a fresh clone: it clears the template docs, resets Git history, and deletes itself.
Record package roles in `AGENTS.md`; `CLAUDE.md` links to it.

```bash
git clone git@github.com:Flexksx/project-bootstrap-template.git <name>
cd <name> && ./init && direnv allow
```

## Run a task

```bash
just format
just lint
just build all
just test billing-api
just start storefront
```

Use `just` for repo tasks, including hooks and CI.
Format and lint run repo-wide; pass `-f` to bypass the Moon cache.

## Add a package

```bash
just new python
just new sveltekit
just new nuxt
```

The scaffold asks for a kebab-case name, stages `packages/<name>` so Nix can see it, and refreshes the recipe indexes.
Avoid the name all; it collides with repo-wide recipes.
Without direnv, re-enter `nix develop`.
Run `just sync` after changing package membership or tasks by hand.
