import type { StudioEvent } from "../types";
import { getSubscribers } from "./event-registry";

export function publishEvent(
  event: StudioEvent,
): void {

  const subscribers = getSubscribers(
    event.type,
  );

  for (const subscriber of subscribers) {
    subscriber(event);
  }

}
