import type {
  RendererLoader,
} from "./renderer-registry";

import {
  hasRenderer,
  registerRenderer,
} from "./renderer-registry";

export interface PluginRendererDefinition {

  panelId: string;

  loader: RendererLoader;

}

export function registerPluginRenderers(

  renderers: readonly PluginRendererDefinition[],

): void {

  for (const renderer of renderers) {

    if (hasRenderer(renderer.panelId)) {
      continue;
    }

    registerRenderer(
      renderer.panelId,
      renderer.loader,
    );

  }

}
