import type {
  PanelDefinition,
} from "./panel.types";

import {
  registerPanel,
  unregisterPanel,
  getPanel,
  getPanels,
  hasPanel,
} from "./panel-registry";

export class PanelService {

  register(
    panel: PanelDefinition,
  ): void {

    registerPanel(panel);

  }

  unregister(
    id: string,
  ): void {

    unregisterPanel(id);

  }

  get(
    id: string,
  ): PanelDefinition | undefined {

    return getPanel(id);

  }

  list():

  readonly PanelDefinition[] {

    return getPanels();

  }

  exists(
    id: string,
  ): boolean {

    return hasPanel(id);

  }

}

export const panelService =
  new PanelService();

