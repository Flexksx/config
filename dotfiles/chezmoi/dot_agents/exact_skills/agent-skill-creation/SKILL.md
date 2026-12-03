---
name: agent-skill-creation
description: >
  Write and review agent skill instructions and SKILL.md descriptions.
  Use when creating or editing a skill, or when a skill loads on the wrong prompts or gives unclear directions.
  Do not use for ordinary project documentation that is not an agent skill.
---

# Creating agent skills

## Providing actionable instructions

Write each instruction so the agent can carry it out:

- Name what the agent must read or change, such as a file, a function or a user's answer.
- Say what the agent must do with it, such as search for callers, edit a field or run a command.
- State what to do when a search finds nothing, a command fails or an input is missing.
- Write conditions that the agent can check, and state what to do when each condition is met.
- For choices, state how to compare the options and what to do with the result.
- Number steps that must happen in order.
- State when to stop and ask the user for input or approval.
- Do not require approval unless the user or an applicable instruction requires it.
- Keep the work within the scope the user requested.

Do not use words such as “relevant”, “meaningful”, “appropriate” or “material” in place of a list or a test.

Name the files, facts or conditions the agent should look for instead.

```text
# Bad: the agent must guess which callers and tests to use.
Review relevant callers and run appropriate tests.

# Good: the agent can search, act and report a missing test.
Search for imports and calls of each changed public function.
Update affected callers, then run the existing tests for those functions.
If no tests exist, exercise the changed behavior and report how it was checked.
```

Before finishing, read each instruction and check:

1. Does it name what to read or change?
2. Does it say what action to take?
3. Can the agent check each condition without guessing what a qualifier means?
4. Does it say what to do when the required input is missing or a step fails?
5. Does it stay within the user's request and authorization?

Rewrite instructions that fail these checks.

Do not add a failure case to a step that cannot fail or does not depend on an input.

## Writing skill descriptions

Write descriptions that tell the agent when to load the skill:

- Describe the knowledge the skill provides.
- Name the files, extensions, commands, symbols or user requests that should load it.
- State when to use the skill even if the user does not name a file or tool.
- State what the skill does not cover, and name the alternative skill if there is one.
- Put workflow steps and modes in the skill body.
- Do not claim a trigger already claimed by another skill.
- Keep the description under 1024 characters.
- Divide the skill listing's character budget by the number of installed skills when choosing a shorter limit.
- Put file types in the description because pi has no `paths` frontmatter field.

```yaml
description: >
  <Knowledge the skill provides>.
  Use when <files, commands, symbols or user requests>.
  Use even <case where the user names no file or tool>.
  Do not use for <out of scope>; use <other skill> instead.
```

## Testing when a skill loads

Test routing when a skill never loads, loads for the wrong prompts or loads too often.

1. Write 10 prompts that should load the skill.
2. Write 10 prompts that share its keywords but should not load it.
3. Run each prompt three times in a fresh session and count reads of the skill file.
4. Fix the description if a prompt that should load it reads it fewer than twice, or a prompt that should not load it reads it more than once.
5. Repeat the test after changing the description.

See `agentskills.io/skill-creation/optimizing-descriptions` for the prompt split.

```sh
pi --mode json -p "<prompt>" | grep -q "skills/<name>/SKILL.md" && echo hit || echo miss
```

## Checking descriptions with the linter

Run the linter from this skill's directory:

```sh
bun scripts/lint.ts ~/.agents/skills
```

The linter checks triggers, signals, boundaries and duplicate signals.

Exit code 1 means a check failed.
