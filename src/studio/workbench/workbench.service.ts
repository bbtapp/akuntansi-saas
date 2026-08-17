import type {
  WorkbenchState,
  WorkbenchRegionId,
} from "./workbench.types";

export function showRegion(

  state: WorkbenchState,

  region: WorkbenchRegionId,

): WorkbenchState {

  return {

    ...state,

    regions: {

      ...state.regions,

      [region]: {

        ...state.regions[region],

        visible: true,

      },

    },

  };

}

export function hideRegion(

  state: WorkbenchState,

  region: WorkbenchRegionId,

): WorkbenchState {

  return {

    ...state,

    regions: {

      ...state.regions,

      [region]: {

        ...state.regions[region],

        visible: false,

      },

    },

  };

}

export function toggleRegion(

  state: WorkbenchState,

  region: WorkbenchRegionId,

): WorkbenchState {

  return {

    ...state,

    regions: {

      ...state.regions,

      [region]: {

        ...state.regions[region],

        visible:
          !state.regions[region].visible,

      },

    },

  };

}

export function setFullscreen(

  state: WorkbenchState,

  fullscreen: boolean,

): WorkbenchState {

  return {

    ...state,

    fullscreen,

  };

}
