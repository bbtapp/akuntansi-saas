import type {
  StudioState,
  Command,
} from "../types";

import { executeCommand } from "../commands";

export function executeStudioCommand(
  state: StudioState,
  command: Command,
): StudioState {

  return executeCommand(
    state,
    command,
  );

}

export function undoStudioCommand(
  state: StudioState,
): StudioState {

  return state;

}

export function redoStudioCommand(
  state: StudioState,
): StudioState {

  return state;

}
