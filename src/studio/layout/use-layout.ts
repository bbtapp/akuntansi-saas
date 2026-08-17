import { useStudio } from "../core";

import {
  LayoutActions,
} from "./layout.actions";

import type {
  LayoutTab,
} from "./layout.types";

export function useLayout() {

  const {
    state,
    dispatch,
  } = useStudio();

  return {

    layout: state.layout,

    addTab(
      nodeId: string,
      tab: LayoutTab,
    ) {

      dispatch({

        type: LayoutActions.AddTab,

        payload: {

          nodeId,

          tab,

        },

      });

    },

    removeTab(
      nodeId: string,
      tabId: string,
    ) {

      dispatch({

        type: LayoutActions.RemoveTab,

        payload: {

          nodeId,

          tabId,

        },

      });

    },

    setActiveTab(
      nodeId: string,
      tabId: string,
    ) {

      dispatch({

        type: LayoutActions.SetActiveTab,

        payload: {

          nodeId,

          tabId,

        },

      });

    },

  };

}
