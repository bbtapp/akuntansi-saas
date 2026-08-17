import type {
  StudioEvent,
  StudioState,
} from "../types";

import {
  publishEvent,
} from "../events";

export function publishStudioEvent(
  state: StudioState,
  event: StudioEvent,
): StudioState {

  publishEvent(event);

  return {
    ...state,
    event: {
      ...state.event,
      publishing: false,
    },
  };

}
