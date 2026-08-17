export interface Command {

  id: string;

  type: string;

  label: string;

  timestamp: number;

  payload: Record<string, unknown>;

}

export interface CommandHistory {

  undoStack: Command[];

  redoStack: Command[];

}

export interface CommandState {

  current: Command | null;

  history: CommandHistory;

  executing: boolean;

}
