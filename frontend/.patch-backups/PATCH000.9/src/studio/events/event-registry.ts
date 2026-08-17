import type { StudioEvent } from "../types";
import type { EventSubscriber } from "./types";

export interface EventSubscription {

  id: string;

  eventType: string;

  subscriber: EventSubscriber;

}

const registry = new Map<
  string,
  Map<string, EventSubscriber>
>();

export function subscribe(

  eventType: string,

  id: string,

  subscriber: EventSubscriber,

): void {

  let subscribers = registry.get(eventType);

  if (!subscribers) {

    subscribers = new Map();

    registry.set(
      eventType,
      subscribers,
    );

  }

  subscribers.set(
    id,
    subscriber,
  );

}

export function unsubscribe(

  eventType: string,

  id: string,

): void {

  registry
    .get(eventType)
    ?.delete(id);

}

export function getSubscribers(

  eventType: string,

): EventSubscriber[] {

  return Array.from(
    registry.get(eventType)?.values() ?? [],
  );

}

export function hasSubscribers(

  eventType: string,

): boolean {

  return (
    registry.get(eventType)?.size ?? 0
  ) > 0;

}

export function clearSubscribers(): void {

  registry.clear();

}
