import type { PromptOutcome } from "../run/domain.ts";

export type SessionEvent =
	| { readonly kind: "question"; readonly id: string; readonly text: string }
	| { readonly kind: "settled"; readonly outcome: PromptOutcome; readonly endedAt: number };

export interface Session {
	prompt(text: string): AsyncIterable<SessionEvent>;
	answer(questionId: string, text: string): Promise<void>;
	abort(): Promise<void>;
}
