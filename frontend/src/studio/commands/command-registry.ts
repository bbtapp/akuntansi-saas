import type { StudioState } from "../types";
import type { Command } from "../types";

export interface CommandContext {

  state: StudioState;

}

export interface CommandHandler {

  execute(
    context: CommandContext,
    command: Command,
  ): StudioState;

  undo?(
    context: CommandContext,
    command: Command,
  ): StudioState;

  redo?(
    context: CommandContext,
    command: Command,
  ): StudioState;

}

const registry = new Map<string, CommandHandler>();

export function registerCommand(

  type: string,

  handler: CommandHandler,

): void {

  registry.set(type, handler);

}

export function getCommandHandler(

  type: string,

): CommandHandler | undefined {

  return registry.get(type);

}

export function hasCommand(

  type: string,

): boolean {

  return registry.has(type);

}

export function clearCommands(): void {

  registry.clear();

}
