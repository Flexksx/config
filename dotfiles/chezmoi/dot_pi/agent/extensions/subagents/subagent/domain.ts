export interface ModelReference {
	readonly provider: string;
	readonly id: string;
}

export interface Subagent {
	readonly id: string;
	readonly model?: ModelReference;
}
