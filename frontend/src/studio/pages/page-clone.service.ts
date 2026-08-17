import type { PreviewComponent } from "../types/preview.types";

function cloneComponent(component: PreviewComponent): PreviewComponent {
  const cloned = structuredClone(component);

  return {
    ...cloned,
    id: crypto.randomUUID(),
    children: cloned.children?.map(cloneComponent),
  };
}

export function clonePreviewTree(
  components: PreviewComponent[],
): PreviewComponent[] {
  return components.map(cloneComponent);
}
