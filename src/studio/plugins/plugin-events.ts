import {
  publishEvent,
  StudioEvents,
} from "../events";

import type {
  StudioPlugin,
} from "./plugin.types";

export function publishPluginInstalled(
  plugin: StudioPlugin,
) {

  publishEvent({

    id: crypto.randomUUID(),

    type: StudioEvents.PluginInstalled,

    timestamp: Date.now(),

    source: "plugin",

    payload: plugin,

  });

}

export function publishPluginActivated(
  plugin: StudioPlugin,
) {

  publishEvent({

    id: crypto.randomUUID(),

    type: StudioEvents.PluginActivated,

    timestamp: Date.now(),

    source: "plugin",

    payload: plugin,

  });

}

export function publishPluginDeactivated(
  plugin: StudioPlugin,
) {

  publishEvent({

    id: crypto.randomUUID(),

    type: StudioEvents.PluginDeactivated,

    timestamp: Date.now(),

    source: "plugin",

    payload: plugin,

  });

}
