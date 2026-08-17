import { useStudio } from "@/studio";

import {
  PanelActions,
} from "../panel.actions";

import {
  panelService,
} from "../panel.service";

import type {
  PanelDefinition,
} from "../panel.types";

export function usePanel() {

  const {
    state,
    dispatch,
  } = useStudio();

  return {

    state: state.panels,

    open(panelId: string) {

      dispatch({

        type: PanelActions.OpenPanel,

        payload: {

          panelId,

        },

      });

    },

    close(panelId: string) {

      dispatch({

        type: PanelActions.ClosePanel,

        payload: {

          panelId,

        },

      });

    },

    activate(panelId: string) {

      dispatch({

        type: PanelActions.SetActivePanel,

        payload: {

          panelId,

        },

      });

    },

    register(
      panel: PanelDefinition,
    ) {

      panelService.register(panel);

    },

    unregister(
      panelId: string,
    ) {

      panelService.unregister(panelId);

    },

    get(panelId: string) {

      return panelService.get(panelId);

    },

    list() {

      return panelService.list();

    },

    exists(panelId: string) {

      return panelService.exists(panelId);

    },

  };

}
