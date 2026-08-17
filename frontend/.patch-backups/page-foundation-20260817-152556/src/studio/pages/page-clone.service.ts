import type { PreviewComponent } from "../types/preview.types";

function cloneComponentTree(
  components: PreviewComponent[],
): PreviewComponent[] {
  return components.map(cloneComponent);
}

function cloneComponent(component: PreviewComponent): PreviewComponent {
  const cloned = structuredClone(component);

  return {
    ...cloned,
    id: crypto.randomUUID(),
    children: cloned.children
      ? cloneComponentTree(cloned.children)
      : undefined,
  };
}

export function clonePreviewTree(
  components: PreviewComponent[],
): PreviewComponent[] {
  return cloneComponentTree(components);
}
