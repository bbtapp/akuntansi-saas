import type {
  LayoutState,
  LayoutNode,
  LayoutTab,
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

export function moveTab(

  state: LayoutState,

  fromNodeId: string,

  toNodeId: string,

  tabId: string,

): LayoutState {

  const next = clone(state);

  let movingTab: LayoutTab | undefined;

  visit(next.root, node => {

    if (node.id !== fromNodeId || !node.tabs) {
      return;
    }

    const index =
      node.tabs.findIndex(
        tab => tab.id === tabId,
      );

    if (index < 0) {
      return;
    }

    movingTab = node.tabs[index];

    node.tabs.splice(index, 1);

    if (node.activeTabId === tabId) {
      node.activeTabId =
        node.tabs[0]?.id;
    }

  });

  if (!movingTab) {
    return next;
  }

  visit(next.root, node => {

    if (node.id !== toNodeId) {
      return;
    }

    node.tabs ??= [];

    node.tabs.push(movingTab);

    node.activeTabId = movingTab.id;

  });

  return next;

}

export function reorderTabs(

  state: LayoutState,

  nodeId: string,

  fromIndex: number,

  toIndex: number,

): LayoutState {

  const next = clone(state);

  visit(next.root, node => {

    if (node.id !== nodeId || !node.tabs) {
      return;
    }

    if (
      fromIndex < 0 ||
      fromIndex >= node.tabs.length ||
      toIndex < 0 ||
      toIndex >= node.tabs.length
    ) {
      return;
    }

    const [tab] =
      node.tabs.splice(fromIndex, 1);

    node.tabs.splice(
      toIndex,
      0,
      tab,
    );

  });

  return next;

}
