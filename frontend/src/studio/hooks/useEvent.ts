import { useCallback, useEffect } from "react";

import {
  publishEvent,
  subscribe,
  unsubscribe,
} from "../events";

import type {
  StudioEvent,
} from "../types";

import type {
  EventSubscriber,
} from "../events";

export function useEvent() {

  const publish = useCallback(

    (event: StudioEvent) => {

      publishEvent(event);

    },

    [],

  );

  const listen = useCallback(

    (

      eventType: string,

      id: string,

      subscriber: EventSubscriber,

    ) => {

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

    [],

  );

  return {

    publish,

    listen,

  };

}

export function useEventListener(

  eventType: string,

  id: string,

  subscriber: EventSubscriber,

) {

  useEffect(() => {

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

  }, [

    eventType,

    id,

    subscriber,

  ]);

}
