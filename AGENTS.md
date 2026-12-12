# AI Agents Instructions

## Markdown Style

Each sentence in a markdown file must start on a new line.

This keeps diffs clean and makes sentence-level edits easier to review.

Do not wrap multiple sentences onto the same line.

It is important to avoid redundant information,
repeating the same thing in other words.

Code examples should be brief and illustrate functionality

When you're done with any changes, run `just ci` to check that lint is passing.

### Code examples

Blocks with code examples should contain the example and the
counter-example as a piece of the same code block.

Separate them with comments rather than adding a new code block.

## Rebuilding

Never rebuild the system `nix` configuration.

Use `just build` to verify that Nix changes build correctly before applying them.

Do that only for nix-related changes, not for other configuration changes.

## Code quality

The deterministic self-checks live in the `code-quality` agent skill.
Invoke it for any coding work in this repo.

## Source of truth for configuration

The configs are managed only in this repo and are applied from this repo using chezmoi.
No config files must be added directly into ~/.config or ~/.local, it must be configuration that's comming from here and applied using chezmoi.
