import type { ExplorerNode } from "../types";

export function createRegistry(
  tree: ExplorerNode[] = [],
) {

  return {

    tree,

  };

}
