import type {
  LayoutNode,
  LayoutState,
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

export function addTab(

  state: LayoutState,

  nodeId: string,

  tab: LayoutTab,

): LayoutState {

  const next = clone(state);

  visit(next.root, node => {

    if (node.id !== nodeId) {
      return;
    }

    node.tabs ??= [];

    node.tabs.push(tab);

    node.activeTabId = tab.id;

  });

  return next;

}

export function removeTab(

  state: LayoutState,

  nodeId: string,

  tabId: string,

): LayoutState {

  const next = clone(state);

  visit(next.root, node => {

    if (node.id !== nodeId) {
      return;
    }

    if (!node.tabs) {
      return;
    }

    node.tabs =
      node.tabs.filter(
        tab => tab.id !== tabId,
      );

    if (node.activeTabId === tabId) {

      node.activeTabId =
        node.tabs[0]?.id;

    }

  });

  return next;

}

export function setActiveTab(

  state: LayoutState,

  nodeId: string,

  tabId: string,

): LayoutState {

  const next = clone(state);

  visit(next.root, node => {

    if (
      node.id === nodeId &&
      node.tabs?.some(
        tab => tab.id === tabId,
      )
    ) {

      node.activeTabId = tabId;

    }

  });

  return next;

}
