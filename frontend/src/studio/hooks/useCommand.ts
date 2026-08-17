import { useCallback, useMemo } from "react";

import { useStudio } from "./useStudio";

import type { Command } from "../types";

export function useCommand() {

  const { state, dispatch } = useStudio();

  const command = state.command;

  const canUndo = useMemo(
    () => command.history.undoStack.length > 0,
    [command.history.undoStack],
  );

  const canRedo = useMemo(
    () => command.history.redoStack.length > 0,
    [command.history.redoStack],
  );

  const execute = useCallback(

    (cmd: Command) => {

      dispatch({
        type: "EXECUTE_COMMAND",
        payload: cmd,
      });

    },

    [dispatch],

  );

  const undo = useCallback(

    () => {

      dispatch({
        type: "UNDO_COMMAND",
      });

    },

    [dispatch],

  );

  const redo = useCallback(

    () => {

      dispatch({
        type: "REDO_COMMAND",
      });

    },

    [dispatch],

  );

  return {

    current: command.current,

    history: command.history,

    executing: command.executing,

    canUndo,

    canRedo,

    execute,

    undo,

    redo,

  };

}
