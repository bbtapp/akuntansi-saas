import {
  lazy,
} from "react";

import type {
  ComponentType,
  LazyExoticComponent,
} from "react";

import {
  getRenderer,
} from "./renderer-registry";

const cache = new Map<
  string,
  LazyExoticComponent<ComponentType<any>>
>();

export class RendererService {

  resolve(

    panelId: string,

  ): LazyExoticComponent<ComponentType<any>> | undefined {

    const cached =
      cache.get(panelId);

    if (cached) {
      return cached;
    }

    const loader =
      getRenderer(panelId);

    if (!loader) {
      return;
    }

    const component =
      lazy(loader);

    cache.set(
      panelId,
      component,
    );

    return component;

  }

  preload(
    panelId: string,
  ): Promise<void> {

    const loader =
      getRenderer(panelId);

    if (!loader) {
      return Promise.resolve();
    }

    return loader()
      .then(() => undefined);

  }

  invalidate(
    panelId: string,
  ): void {

    cache.delete(panelId);

  }

  clear(): void {

    cache.clear();

  }

}

export const rendererService =
  new RendererService();

