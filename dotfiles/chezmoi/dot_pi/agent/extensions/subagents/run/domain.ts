import type { Subagent } from "../subagent/domain.ts";

export interface RunIdentity {
	readonly id: string;
	readonly subagent: Subagent;
	readonly task: string;
}

export type PromptOrigin = "parent" | "user";

export type PromptOutcome =
	| { readonly kind: "succeeded"; readonly report: string }
	| { readonly kind: "failed"; readonly error: string }
	| { readonly kind: "aborted" };

export interface RunStateOwner {
	current(): Run;
	replace(expected: Run, next: Run): boolean;
}

export class RunningRun {
	readonly kind = "running" as const;

	constructor(
		readonly identity: RunIdentity,
		readonly origin: PromptOrigin,
	) {}

	questionAsked(questionId: string, question: string): WaitingRun {
		return new WaitingRun(this.identity, this.origin, questionId, question);
	}

	promptFinished(outcome: PromptOutcome, endedAt: number): FinishedRun {
		return new FinishedRun(this.identity, this.origin, outcome, endedAt);
	}
}

export class WaitingRun {
	readonly kind = "waiting" as const;

	constructor(
		readonly identity: RunIdentity,
		readonly origin: PromptOrigin,
		readonly questionId: string,
		readonly question: string,
	) {}

	answerAccepted(): RunningRun {
		return new RunningRun(this.identity, this.origin);
	}

	promptFinished(outcome: PromptOutcome, endedAt: number): FinishedRun {
		return new FinishedRun(this.identity, this.origin, outcome, endedAt);
	}
}

export class FinishedRun {
	readonly kind = "finished" as const;

	constructor(
		readonly identity: RunIdentity,
		readonly origin: PromptOrigin,
		readonly outcome: PromptOutcome,
		readonly endedAt: number,
	) {}

	followUpStarted(): RunningRun {
		return new RunningRun(this.identity, "user");
	}
}

export type Run = RunningRun | WaitingRun | FinishedRun;
