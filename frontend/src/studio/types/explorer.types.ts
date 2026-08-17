export interface ExplorerNode {

  id: string;

  name: string;

  type: string;

  icon?: string;

  children?: ExplorerNode[];

}

export interface ExplorerState {

  tree: ExplorerNode[];

  expandedIds: string[];

  selectedId: string | null;

  search: string;

}
