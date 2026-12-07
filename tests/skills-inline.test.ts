import { describe, expect, test } from "bun:test";
import {
	matchSkill,
	SkillMatchKind,
} from "../dotfiles/chezmoi/dot_pi/agent/extensions/skills-inline/skill.ts";

const skills = [
	{ name: "review", path: "/skills/review/SKILL.md" },
	{ name: "review-code", path: "/skills/review-code/SKILL.md" },
];

describe("skill matching", () => {
	test("prefers an exact match over a longer prefix", () => {
		expect(matchSkill("review", skills)).toEqual({
			kind: SkillMatchKind.MATCHED,
			skill: skills[0],
		});
	});

	test("returns both skills for an ambiguous prefix", () => {
		expect(matchSkill("rev", skills)).toEqual({ kind: SkillMatchKind.AMBIGUOUS, skills });
	});

	test("returns unmatched for a name that does not exist", () => {
		expect(matchSkill("missing", skills)).toEqual({ kind: SkillMatchKind.UNMATCHED });
	});
});
