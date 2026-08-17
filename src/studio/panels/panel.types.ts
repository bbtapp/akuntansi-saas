import type {
  ComponentType,
} from "react";

export interface PanelDefinition {

  id: string;

  title: string;

  component: ComponentType;

}

export interface PanelState {

  activePanelIds: string[];

}
