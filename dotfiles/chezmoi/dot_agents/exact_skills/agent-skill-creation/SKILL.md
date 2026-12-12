---
name: agent-skill-creation
description: >
  Write and review agent skill instructions and `SKILL.md` descriptions.
  Use when creating or editing a skill, or when a skill loads on the wrong prompts or gives unclear directions.
  Do not use for ordinary project documentation that is not an agent skill.
---

# Creating agent skills

## Write instructions

Give the agent information it needs to perform the task and make decisions.
Remove generic advice, repetition, and work outside the user's request.

Name the action and what it applies to.
Explain how to choose when the answer is not obvious.
Say what to do when missing input or failure changes the outcome.
Keep the work within the user's scope and authorization.

```text
# Vague: neither the callers nor the tests are identified.
Review relevant callers and run appropriate tests.

# Actionable: the agent can find callers and select tests for the changed behavior.
Search for imports and calls of each changed public function.
Update affected callers and run the existing tests for those functions.
If no tests exist, exercise the changed behavior and report how it was checked.
```

## Writing skill descriptions

Write descriptions that tell the agent when to load the skill:

- Describe the knowledge the skill provides.
- Name the files, extensions, commands, symbols or user requests
  that should load it.
- State when to use the skill if the user does not name a file or tool.
- State what the skill does not cover.
  Name the alternative skill if there is one.
- Put workflow steps and modes in the skill body.
- Do not claim a trigger already claimed by another skill.
- Keep the description under 1024 characters.
- Divide the skill listing's character budget by the number of installed skills
  when choosing a shorter limit.
- Put file types in the description because pi has no paths frontmatter field.

```yaml
description: >
  <Knowledge the skill provides>.
  Use when <files, commands, symbols or user requests>.
  Use even <case where the user names no file or tool>.
  Do not use for <out of scope>; use <other skill> instead.
```

## Test skill selection

When selection is unreliable, compare requests that should load the skill
with similar requests that should not.
Include requests that describe the task without naming the skill.
If the agent exposes skill selection, test the requests in fresh sessions.
Repeat after changing the description.
Otherwise, report that selection was not tested.

Run the optional description linter from this skill's directory:

```sh
bun scripts/lint.ts ~/.agents/skills
```

Review its findings against the skill's purpose and neighboring skills.
Its checks use patterns and cannot decide whether a description is useful.
