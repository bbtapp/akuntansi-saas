import {
  publishEvent,
  StudioEvents,
} from "../events";

export function publishPersistenceLoaded() {

  publishEvent({

    id: crypto.randomUUID(),

    type: StudioEvents.PersistenceLoaded,

    timestamp: Date.now(),

    source: "persistence",

    payload: null,

  });

}

export function publishPersistenceSaved() {

  publishEvent({

    id: crypto.randomUUID(),

    type: StudioEvents.PersistenceSaved,

    timestamp: Date.now(),

    source: "persistence",

    payload: null,

  });

}

export function publishPersistenceFailed(
  error: unknown,
) {

  publishEvent({

    id: crypto.randomUUID(),

    type: StudioEvents.PersistenceFailed,

    timestamp: Date.now(),

    source: "persistence",

    payload: error,

  });

}
