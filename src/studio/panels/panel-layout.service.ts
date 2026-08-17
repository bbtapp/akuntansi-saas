import type {
  LayoutState,
} from "@/studio/layout";

import {
  addTab,
} from "@/studio/layout";

import type {
  PanelDefinition,
} from "./panel.types";

import {
  panelService,
} from "./panel.service";

export interface OpenPanelOptions {

  nodeId: string;

  panelId: string;

}

export function openPanelInLayout(

  layout: LayoutState,

  options: OpenPanelOptions,

): LayoutState {

  const panel: PanelDefinition | undefined =
    panelService.get(options.panelId);

  if (!panel) {
    return layout;
  }

  return addTab(

    layout,

    options.nodeId,

    {

      id: crypto.randomUUID(),

      panelId: panel.id,

      title: panel.title,

    },

  );

}
