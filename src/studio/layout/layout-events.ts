import {
  publishEvent,
  StudioEvents,
} from "../events";

export function publishLayoutChanged(
  payload: unknown,
): void {

  publishEvent({

    id: crypto.randomUUID(),

    type: StudioEvents.LayoutChanged,

    timestamp: Date.now(),

    source: "layout",

    payload,

  });

}
