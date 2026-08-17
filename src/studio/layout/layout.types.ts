export type LayoutDirection =
  | "horizontal"
  | "vertical";

export interface LayoutPanel {

  id: string;

  title: string;

}

export interface LayoutTab {

  id: string;

  panelId: string;

}

export interface LayoutNode {

  id: string;

  direction?: LayoutDirection;

  size?: number;

  children?: LayoutNode[];

  tabs?: LayoutTab[];

  activeTabId?: string;

}

export interface LayoutState {

  root: LayoutNode;

}
