import { expect, mock, test } from "bun:test";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

mock.module("@earendil-works/pi-coding-agent", () => ({ CustomEditor: mock() }));
mock.module("@earendil-works/pi-tui", () => ({
	Text: mock(),
	Input: mock(),
	SelectList: mock(),
	fuzzyFilter: mock(),
	truncateToWidth: mock(),
	decodeKittyPrintable: mock(),
	isKeyRelease: mock(),
}));

const { default: skillsExtension } = await import(
	"../dotfiles/chezmoi/dot_pi/agent/extensions/skills-inline/index.ts"
);
const directory = mkdtempSync(join(tmpdir(), "pi-skills-test-"));
const path = join(directory, "SKILL.md");
writeFileSync(path, "Test skill instructions");

let beforeAgentStart: (
	event: { messageType: string; prompt: string },
	context: unknown,
) => Promise<unknown>;
skillsExtension({
	on: (event: string, handler: typeof beforeAgentStart) => {
		if (event === "before_agent_start") {
			beforeAgentStart = handler;
		}
	},
	getCommands: () => [
		{ name: "skill:software-engineering", source: "skill", sourceInfo: { path } },
	],
	registerMessageRenderer: mock(),
} as never);

test("a dollar skill reference loads its instructions once", async () => {
	const result = await beforeAgentStart(
		{ messageType: "user", prompt: "Use $software-engineering and $software-engineering" },
		{ ui: { notify: mock() } },
	);
	expect(result).toMatchObject({
		message: { details: { skills: ["software-engineering"] } },
	});
	expect(JSON.stringify(result).match(/Test skill instructions/g)).toHaveLength(1);
});
