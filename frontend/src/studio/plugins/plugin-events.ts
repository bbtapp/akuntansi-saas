import type {
  StudioEvent,
} from "../types";

import type {
  EventSubscriber,
} from "../events";

import {
  publishEvent,
  subscribe,
  unsubscribe,
} from "../events";

export interface PluginEventApi {

  publish(
    event: StudioEvent,
  ): void;

  subscribe(
    eventType: string,
    id: string,
    subscriber: EventSubscriber,
  ): () => void;

}

export function createPluginEventApi(): PluginEventApi {

  return {

    publish(event) {

      publishEvent(event);

    },

    subscribe(
      eventType,
      id,
      subscriber,
    ) {

      subscribe(
        eventType,
        id,
        subscriber,
      );

      return () =>
        unsubscribe(
          eventType,
          id,
        );

    },

  };

}
