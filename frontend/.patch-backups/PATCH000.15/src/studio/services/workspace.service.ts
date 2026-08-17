import type {
  WorkspaceState,
  WorkspaceTab,
} from "../types";

export function openTab(
  state: WorkspaceState,
  tab: WorkspaceTab,
): WorkspaceState {

  const exists = state.session.tabs.some(
    item => item.id === tab.id,
  );

  if (exists) {
    return {
      ...state,
      session: {
        ...state.session,
        activeTabId: tab.id,
      },
    };
  }

  return {
    ...state,
    session: {
      ...state.session,
      tabs: [
        ...state.session.tabs,
        tab,
      ],
      activeTabId: tab.id,
    },
  };

}

export function closeTab(
  state: WorkspaceState,
  tabId: string,
): WorkspaceState {

  const tabs = state.session.tabs.filter(
    tab => tab.id !== tabId,
  );

  const activeTabId =
    state.session.activeTabId === tabId
      ? tabs.at(-1)?.id ?? null
      : state.session.activeTabId;

  return {
    ...state,
    session: {
      ...state.session,
      tabs,
      activeTabId,
    },
  };

}

export function activateTab(
  state: WorkspaceState,
  tabId: string,
): WorkspaceState {

  const exists = state.session.tabs.some(
    tab => tab.id === tabId,
  );

  if (!exists) {
    return state;
  }

  return {
    ...state,
    session: {
      ...state.session,
      activeTabId: tabId,
    },
  };

}

export function renameWorkspace(
  state: WorkspaceState,
  name: string,
): WorkspaceState {

  return {
    ...state,
    workspace: {
      ...state.workspace,
      name,
    },
  };

}
