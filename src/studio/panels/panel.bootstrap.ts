import type {
  PanelDefinition,
} from "./panel.types";

import {
  panelService,
} from "./panel.service";

export function registerPanels(
  panels: readonly PanelDefinition[],
): void {

  for (const panel of panels) {

    if (!panelService.exists(panel.id)) {
      panelService.register(panel);
    }

  }

}
