import type {
  LayoutDirection,
  LayoutNode,
  LayoutState,
} from "./layout.types";

function clone<T>(value: T): T {
  return structuredClone(value);
}

function visit(
  node: LayoutNode,
  callback: (node: LayoutNode) => void,
): void {

  callback(node);

  if (!node.children) {
    return;
  }

  for (const child of node.children) {
    visit(child, callback);
  }

}

export function splitNode(

  state: LayoutState,

  nodeId: string,

  direction: LayoutDirection,

): LayoutState {

  const next = clone(state);

  visit(next.root, node => {

    if (node.id !== nodeId) {
      return;
    }

    if (node.children?.length) {
      return;
    }

    const existingTabs = node.tabs ?? [];
    const activeTabId = node.activeTabId;

    node.direction = direction;

    node.tabs = undefined;
    node.activeTabId = undefined;

    node.children = [

      {
        id: crypto.randomUUID(),
        size: 50,
        tabs: existingTabs,
        activeTabId,
      },

      {
        id: crypto.randomUUID(),
        size: 50,
        tabs: [],
      },

    ];

  });

  return next;

}
