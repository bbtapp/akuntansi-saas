import type {
  LazyExoticComponent,
  ComponentType,
} from "react";

export interface RendererDefinition {

  panelId: string;

  component: LazyExoticComponent<
    ComponentType<any>
  >;

}

export interface RendererState {

  renderedPanels: string[];

}
