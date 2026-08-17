import type {
  LazyExoticComponent,
  ComponentType,
} from "react";

export type RendererFactory =
  () => LazyExoticComponent<ComponentType<any>>;

const registry = new Map<
  string,
  RendererFactory
>();

export function registerRenderer(

  panelId: string,

  factory: RendererFactory,

): void {

  if (registry.has(panelId)) {
    throw new Error(
      `Renderer '${panelId}' is already registered.`,
    );
  }

  registry.set(
    panelId,
    factory,
  );

}

export function unregisterRenderer(
  panelId: string,
): void {

  registry.delete(panelId);

}

export function hasRenderer(
  panelId: string,
): boolean {

  return registry.has(panelId);

}

export function getRenderer(

  panelId: string,

): RendererFactory | undefined {

  return registry.get(panelId);

}

export function listRenderers():

readonly string[] {

  return Array.from(
    registry.keys(),
  );

}

export function clearRenderers(): void {

  registry.clear();

}
