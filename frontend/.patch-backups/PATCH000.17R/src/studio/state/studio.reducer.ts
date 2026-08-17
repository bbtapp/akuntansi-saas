import type { StudioState } from "../types";
import type { StudioAction } from "./studio.actions";

import {
  selectItem,
  clearSelection,
  toggleSelection,
  setSelectionMode,
  openTab,
  closeTab,
  activateTab,
  renameWorkspace,
} from "../services";

export function studioReducer(
  state: StudioState,
  action: StudioAction,
): StudioState {

  switch (action.type) {

    case "SELECT_ITEM":

      return {
        ...state,
        selection: selectItem(
          state.selection,
          action.payload.item,
          action.payload.source,
        ),
      };

    case "CLEAR_SELECTION":

      return {
        ...state,
        selection: clearSelection(
          state.selection,
        ),
      };

    case "TOGGLE_SELECTION":

      return {
        ...state,
        selection: toggleSelection(
          state.selection,
          action.payload,
        ),
      };

    case "SET_SELECTION_MODE":

      return {
        ...state,
        selection: setSelectionMode(
          state.selection,
          action.payload,
        ),
      };

    case "WORKSPACE_OPEN_TAB":

      return {
        ...state,
        workspace: openTab(
          state.workspace,
          action.payload,
        ),
      };

    case "WORKSPACE_CLOSE_TAB":

      return {
        ...state,
        workspace: closeTab(
          state.workspace,
          action.payload,
        ),
      };

    case "WORKSPACE_ACTIVATE_TAB":

      return {
        ...state,
        workspace: activateTab(
          state.workspace,
          action.payload,
        ),
      };

    case "WORKSPACE_RENAME":

      return {
        ...state,
        workspace: renameWorkspace(
          state.workspace,
          action.payload,
        ),
      };

    default:

      return state;

  }

}
