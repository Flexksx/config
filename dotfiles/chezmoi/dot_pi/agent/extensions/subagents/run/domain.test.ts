import { expect, test } from "bun:test";
import type { Session } from "../session/domain.ts";
import { answerQuestion, executePrompt } from "./application.ts";
import { type Run, RunningRun, type RunStateOwner, WaitingRun } from "./domain.ts";

const identity = { id: "run-1", subagent: { id: "agent-1" }, task: "task" };

const ownerOf = (initial: Run): RunStateOwner => {
	let current = initial;
	return {
		current: () => current,
		replace(expected, next) {
			if (current !== expected) {
				return false;
			}
			current = next;
			return true;
		},
	};
};

test("a settled session settles the running run", async () => {
	const run = new RunningRun(identity, "parent");
	const owner = ownerOf(run);
	const session: Session = {
		async *prompt() {
			yield { kind: "settled", outcome: { kind: "succeeded", report: "done" }, endedAt: 1 };
		},
		async answer() {
			throw new Error("Unexpected answer");
		},
		async abort() {
			throw new Error("Unexpected abort");
		},
	};
	const result = await executePrompt(run, owner, session, "task");
	expect(owner.current()).toBe(result);
	expect(result.outcome).toEqual({ kind: "succeeded", report: "done" });
});

test("a question moves the running run to waiting", async () => {
	const run = new RunningRun(identity, "parent");
	const owner = ownerOf(run);
	let waiting: Run | undefined;
	const session: Session = {
		async *prompt() {
			yield { kind: "question", id: "question-1", text: "Question?" };
			waiting = owner.current();
			yield { kind: "settled", outcome: { kind: "aborted" }, endedAt: 1 };
		},
		async answer() {
			throw new Error("Unexpected answer");
		},
		async abort() {
			throw new Error("Unexpected abort");
		},
	};
	await executePrompt(run, owner, session, "task");
	expect(waiting).toBeInstanceOf(WaitingRun);
	expect((waiting as WaitingRun).question).toBe("Question?");
});

test("a failed answer leaves the question open", async () => {
	const run = new WaitingRun(identity, "parent", "question-1", "Question?");
	const owner = ownerOf(run);
	const session: Session = {
		prompt() {
			throw new Error("Unexpected prompt");
		},
		async answer() {
			throw new Error("delivery failed");
		},
		async abort() {
			throw new Error("Unexpected abort");
		},
	};
	await expect(answerQuestion(run, owner, session, "answer")).rejects.toThrow("delivery failed");
	expect(owner.current()).toBe(run);
});

test("a question accepts at most one answer at a time", async () => {
	const run = new WaitingRun(identity, "parent", "question-1", "Question?");
	const owner = ownerOf(run);
	let release!: () => void;
	const pending = new Promise<void>((resolve) => {
		release = resolve;
	});
	const session: Session = {
		prompt() {
			throw new Error("Unexpected prompt");
		},
		answer: () => pending,
		async abort() {
			throw new Error("Unexpected abort");
		},
	};
	const first = answerQuestion(run, owner, session, "first");
	await expect(answerQuestion(run, owner, session, "second")).rejects.toThrow(
		"Question is no longer open",
	);
	release();
	await first;
	expect(owner.current().kind).toBe("running");
});
