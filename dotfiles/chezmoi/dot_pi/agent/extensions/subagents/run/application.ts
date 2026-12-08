import type { Session } from "../session/domain.ts";
import type {
	FinishedRun,
	PromptOutcome,
	Run,
	RunningRun,
	RunStateOwner,
	WaitingRun,
} from "./domain.ts";

const answersInProgress = new WeakSet<RunStateOwner>();

export const executePrompt = async (
	run: RunningRun,
	owner: RunStateOwner,
	session: Session,
	prompt: string,
): Promise<FinishedRun> => {
	if (owner.current() !== run) {
		throw new Error("Run is no longer running");
	}
	for await (const event of session.prompt(prompt)) {
		const current = owner.current();
		switch (event.kind) {
			case "question": {
				if (current.kind !== "running") {
					throw new Error("Run cannot accept a question");
				}
				const waiting = current.questionAsked(event.id, event.text);
				if (!owner.replace(current, waiting)) {
					throw new Error("Run cannot accept a question");
				}
				break;
			}
			case "settled":
				return settlePrompt(owner, current, event.outcome, event.endedAt);
		}
	}
	throw new Error("Session ended without a prompt outcome");
};

export const answerQuestion = async (
	run: WaitingRun,
	owner: RunStateOwner,
	session: Session,
	text: string,
): Promise<void> => {
	if (owner.current() !== run || answersInProgress.has(owner)) {
		throw new Error("Question is no longer open");
	}
	answersInProgress.add(owner);
	try {
		await session.answer(run.questionId, text);
		owner.replace(run, run.answerAccepted());
	} finally {
		answersInProgress.delete(owner);
	}
};

const settlePrompt = (
	owner: RunStateOwner,
	current: Run,
	outcome: PromptOutcome,
	endedAt: number,
): FinishedRun => {
	switch (current.kind) {
		case "finished":
			throw new Error("Run cannot settle a prompt");
		case "running":
		case "waiting": {
			const settled = current.promptFinished(outcome, endedAt);
			if (!owner.replace(current, settled)) {
				throw new Error("Run changed before the prompt settled");
			}
			return settled;
		}
	}
};
