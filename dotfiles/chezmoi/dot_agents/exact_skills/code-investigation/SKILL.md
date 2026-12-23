---
name: code-investigation
description: >
  Trace features and behavior using language servers, text search, and structural search.
  Use to locate a feature, explain a result, trace a rule or value to its source,
  or find the callers and flows a proposed change would affect.
  Use even without a file or symbol name.
  Do not use for designing the change; use `software-engineering` instead.
---

# Code Investigation

## Pick a starting point

Start from the most specific clue in the request.

- **Locate or explain a feature.** Search for a visible label, command, route, or event name, then follow its registration to the handler.
- **Explain a surprising result.** Start with the exact error, output, or state change and trace backward to the code and inputs that produced it.
- **Find where a rule or value comes from.** Start at the code that uses it and follow assignments, defaults, and overrides to the source that wins for this case.
- **Assess a proposed change.** Find where the behavior is decided, then check callers, other entry points, and tests that depend on it.

## Choose the search by the clue

Start with the tool suited to the evidence you already have:

- **Text or filename:** Use `rg` for labels, route names, and identifiers; use `fd` for filenames.
- **Known symbol:** Use Find References from its declaration to find uses, Go to Definition from a use to jump to its binding, and Hover to inspect its inferred type at that location.
  In Pi, use `lsp_references`, `lsp_definition`, and `lsp_hover`.
- **Repeated code shape:** Use ast-grep for calls, guards, or assignments even if the local names differ.
  It matches syntax, not symbol identity.

Read matches in context and distinguish calls from imports, type annotations, and callback registrations.
For callbacks, trace the registration to the event or framework entry point.
If the client has no suitable language server, or if references miss dynamic dispatch or string-based registration, search the relevant package for names, aliases, and registration keys.
Do not treat an empty result as proof of no callers.

### Trace a Python call with ty

If the client has connected ty to the Python project, find references to the declaration of a function such as refund.
Hover over the order argument at a call site to check whether ty has narrowed it to a paid order.
Jump to the argument's definition and read the assignments and guards to trace its source.
If a change narrows the function's input type, `ty check` can flag incompatible typed calls, but it does not list all callers.
Ruff's server reports lint findings and offers fixes; it does not find symbol references.

### Search for calls and guards

Replace `src/` with the relevant package directory.

```sh
# Find the name in calls, imports, and callback registrations.
rg -n -w 'toRowSelection' src/

# Find direct calls, including multiline calls.
ast-grep run --lang typescript --pattern 'toRowSelection($$$)' src/

# Find length comparisons across different variable names.
ast-grep run --lang typescript --pattern '$ROWS.length === 0' src/
```

The call pattern misses aliased and member calls.
The comparison pattern misses other guard shapes such as `!rows.length`.
Trace each hit to its input before concluding that two guards enforce the same rule.

## Follow the relevant path

Keep one concrete question and scenario in view.
Follow the input or state through the handoffs that affect the outcome.
Check routes, configuration, or dependency wiring when several implementations could run.
Read the condition that selects the branch and trace any values needed to evaluate it.
When a hop is unclear, search for the specific caller, assignment, or registration that would resolve it.
Stop when you can explain the outcome or name the exact fact still missing.
Use a focused test or local reproduction if runtime behavior could change the answer.

## Check the design against the code

Treat names, comments, docs, and tests as clues about intent.
Verify behavior through the code that runs for the scenario.
Judge the design against the feature's requirements and how callers use it.
Check whether a rule advertised by a shared layer is enforced there, repeated in callers, or bypassed by another path when that matters to the answer.
Call out relevant mismatches, duplicated decisions, or avoidable coupling with a concrete consequence.
Describe intent as inferred when the evidence only shows behavior.

## Report the answer

Lead with the answer and cite the decisive file and line for each important hop.
Include the input, condition, or configuration that explains why this path runs.
State what source or tests establish and what still depends on runtime evidence.
For change assessment, name the smallest viable change point and the callers or flows it affects.
