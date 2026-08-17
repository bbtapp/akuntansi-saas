import type {
  Command,
  StudioState,
} from "../types";

import {
  getCommandHandler,
} from "./command-registry";

export function executeCommand(

  state: StudioState,

  command: Command,

): StudioState {

  const handler = getCommandHandler(
    command.type,
  );

  if (!handler) {
    return state;
  }

  return handler.execute(
    { state },
    command,
  );

}


export function undoCommand(

  state: StudioState,

  command: Command,

): StudioState {

  const handler = getCommandHandler(
    command.type,
  );

  if (!handler?.undo) {
    return state;
  }

  return handler.undo(
    { state },
    command,
  );

}

export function redoCommand(

  state: StudioState,

  command: Command,

): StudioState {

  const handler = getCommandHandler(
    command.type,
  );

  if (!handler?.redo) {
    return state;
  }

  return handler.redo(
    { state },
    command,
  );

}
