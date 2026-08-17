import type {
  Command,
  CommandHistory,
} from "../types";

const MAX_HISTORY = 100;

export function pushHistory(
  history: CommandHistory,
  command: Command,
): CommandHistory {

  const undoStack = [
    ...history.undoStack,
    command,
  ].slice(-MAX_HISTORY);

  return {
    undoStack,
    redoStack: [],
  };

}

export function popUndo(
  history: CommandHistory,
): {
  command: Command | null;
  history: CommandHistory;
} {

  if (history.undoStack.length === 0) {
    return {
      command: null,
      history,
    };
  }

  const undoStack = [...history.undoStack];
  const command = undoStack.pop()!;

  return {
    command,
    history: {
      undoStack,
      redoStack: [
        ...history.redoStack,
        command,
      ],
    },
  };

}

export function popRedo(
  history: CommandHistory,
): {
  command: Command | null;
  history: CommandHistory;
} {

  if (history.redoStack.length === 0) {
    return {
      command: null,
      history,
    };
  }

  const redoStack = [...history.redoStack];
  const command = redoStack.pop()!;

  return {
    command,
    history: {
      undoStack: [
        ...history.undoStack,
        command,
      ],
      redoStack,
    },
  };

}

export function clearRedo(
  history: CommandHistory,
): CommandHistory {

  return {
    ...history,
    redoStack: [],
  };

}
