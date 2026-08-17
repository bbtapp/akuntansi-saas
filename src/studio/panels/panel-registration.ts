import type {
  PanelDefinition,
} from "./panel.types";

import {
  panelService,
} from "./panel.service";

export interface PanelRegistrationResult {

  registered: string[];

  skipped: string[];

}

export function registerDynamicPanels(

  panels: readonly PanelDefinition[],

): PanelRegistrationResult {

  const result: PanelRegistrationResult = {

    registered: [],

    skipped: [],

  };

  for (const panel of panels) {

    if (panelService.exists(panel.id)) {

      result.skipped.push(panel.id);

      continue;

    }

    panelService.register(panel);

    result.registered.push(panel.id);

  }

  return result;

}
