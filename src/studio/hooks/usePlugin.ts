import { useCallback } from "react";

import type {
  StudioPlugin,
} from "../plugins";

import {
  installPlugin,
  initializePlugin,
  activatePlugin,
  deactivatePlugin,
  disposePlugin,
  listPlugins,
} from "../plugins";

export function usePlugin() {

  const install = useCallback(

    async (
      plugin: StudioPlugin,
    ) => {

      await installPlugin(
        plugin,
      );

    },

    [],

  );

  const initialize = useCallback(

    async (
      id: string,
    ) => {

      await initializePlugin(
        id,
      );

    },

    [],

  );

  const activate = useCallback(

    async (
      id: string,
    ) => {

      await activatePlugin(
        id,
      );

    },

    [],

  );

  const deactivate = useCallback(

    async (
      id: string,
    ) => {

      await deactivatePlugin(
        id,
      );

    },

    [],

  );

  const dispose = useCallback(

    async (
      id: string,
    ) => {

      await disposePlugin(
        id,
      );

    },

    [],

  );

  return {

    plugins: listPlugins(),

    install,

    initialize,

    activate,

    deactivate,

    dispose,

  };

}
