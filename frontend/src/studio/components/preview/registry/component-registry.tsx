import type { ComponentType } from "react";

import type { PreviewComponent } from "../../../types";

export interface PreviewRendererProps {
  node: PreviewComponent;
  dropTargetId?: string | null;
  dropBefore?: boolean;
  dropPosition?:
    | "top"
    | "bottom"
    | "left"
    | "right"
    | "inside"
    | null;
}

export type PreviewRenderer =
  ComponentType<PreviewRendererProps>;

const registry = new Map<string, PreviewRenderer>();

export function registerRenderer(
  type: string,
  renderer: PreviewRenderer,
): void {
  registry.set(type, renderer);
}

export function getRenderer(
  type: string,
): PreviewRenderer | undefined {
  return registry.get(type);
}

export function hasRenderer(
  type: string,
): boolean {
  return registry.has(type);
}

export function clearRegistry(): void {
  registry.clear();
}
