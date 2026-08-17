import type {
  PanelState,
} from "./panel.types";

export function openPanel(

  state: PanelState,

  panelId: string,

): PanelState {

  if (
    state.activePanelIds.includes(panelId)
  ) {
    return state;
  }

  return {

    ...state,

    activePanelIds: [

      ...state.activePanelIds,

      panelId,

    ],

  };

}

export function closePanel(

  state: PanelState,

  panelId: string,

): PanelState {

  return {

    ...state,

    activePanelIds:
      state.activePanelIds.filter(
        id => id !== panelId,
      ),

  };

}

export function setActivePanel(

  state: PanelState,

  panelId: string,

): PanelState {

  const ids =
    state.activePanelIds.filter(
      id => id !== panelId,
    );

  return {

    ...state,

    activePanelIds: [

      panelId,

      ...ids,

    ],

  };

}
