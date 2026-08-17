import type { ExplorerNode } from "../types";

export function findNode(
  nodes: ExplorerNode[],
  id: string,
): ExplorerNode | undefined {

  for (const node of nodes) {

    if (node.id === id) {
      return node;
    }

    if (node.children) {

      const found = findNode(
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
