import type { PreviewComponent } from "../types";

export function findComponent(
  nodes: PreviewComponent[],
  id: string,
): PreviewComponent | undefined {

  for (const node of nodes) {

    if (node.id === id) {
      return node;
    }

    if (node.children) {

      const found = findComponent(
        node.children,
        id,
      );

      if (found) {
        return found;
      }

    }

  }

  return undefined;

}

export function traverseComponents(
  nodes: PreviewComponent[],
  visitor: (node: PreviewComponent) => void,
): void {

  for (const node of nodes) {

    visitor(node);

    if (node.children) {

      traverseComponents(
        node.children,
        visitor,
      );

    }

  }

}

export function flattenComponents(
  nodes: PreviewComponent[],
): PreviewComponent[] {

  const result: PreviewComponent[] = [];

  traverseComponents(
    nodes,
    node => result.push(node),
  );

  return result;

}
