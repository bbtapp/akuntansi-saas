import type { ExplorerNode } from "../types";

export function filterTree(
  nodes: ExplorerNode[],
  keyword: string,
): ExplorerNode[] {

  if (!keyword.trim()) {
    return nodes;
  }

  const q = keyword.toLowerCase();

  return nodes.flatMap(node => {

    const children = node.children
      ? filterTree(node.children, q)
      : [];

    const matched =
      node.name.toLowerCase().includes(q);

    if (matched || children.length > 0) {

      return [{

        ...node,

        children,

      }];

    }

    return [];

  });

}
