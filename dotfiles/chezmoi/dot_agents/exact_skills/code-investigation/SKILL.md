---
name: code-investigation
description: >
  Narrow a codebase search to the path that explains a feature or behavior.
  Use when asked where a feature lives, what runs after an action, why a result occurs,
  where a rule or value comes from, or what a proposed change would affect.
  Use even when the request names no file or symbol.
  For designing the change itself, use software-engineering.
---

# Code Investigation

## Pick a starting point

Start from the most specific clue in the request.

- **Locate or explain a feature.** Search for a visible label, command, route, or event name, then follow its registration to the handler.
- **Explain a surprising result.** Start with the exact error, output, or state change and trace backward to the code and inputs that produced it.
- **Find where a rule or value comes from.** Start at the code that uses it and follow assignments, defaults, and overrides to the source that wins for this case.
- **Assess a proposed change.** Find where the behavior is decided, then check callers, other entry points, and tests that depend on it.

## Follow the relevant path

Keep one concrete question and scenario in view.
Use `rg` for distinctive text or symbols and `fd` for likely files.
Read the matching definitions and call sites in context.
If a search is noisy, add a more distinctive term or narrow to the relevant app or package.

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
