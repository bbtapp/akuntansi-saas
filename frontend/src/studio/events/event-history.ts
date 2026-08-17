import type {
  StudioEvent,
} from "../types";

const history: StudioEvent[] = [];

export function recordEvent(
  event: StudioEvent,
): void {

  history.push(event);

}

export function getEventHistory(): readonly StudioEvent[] {

  return history;

}

export function clearEventHistory(): void {

  history.length = 0;

}

export function getLastEvent():

  | StudioEvent
  | undefined {

  return history.at(-1);

}
