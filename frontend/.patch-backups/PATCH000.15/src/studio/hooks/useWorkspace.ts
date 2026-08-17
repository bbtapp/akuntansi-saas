import { useCallback, useMemo } from "react";

import { useStudio } from "./useStudio";

import type { WorkspaceTab } from "../types";

export function useWorkspace() {

  const { state, dispatch } = useStudio();

  const workspace = state.workspace;

  const tabs = workspace.session.tabs;

  const activeTab = useMemo(
    () =>
      tabs.find(
        tab => tab.id === workspace.session.activeTabId,
      ) ?? null,
    [tabs, workspace.session.activeTabId],
  );

  const openTab = useCallback(
    (tab: WorkspaceTab) => {
      dispatch({
        type: "WORKSPACE_OPEN_TAB",
        payload: tab,
      });
    },
    [dispatch],
  );

  const closeTab = useCallback(
    (tabId: string) => {
      dispatch({
        type: "WORKSPACE_CLOSE_TAB",
        payload: tabId,
      });
    },
    [dispatch],
  );

  const activateTab = useCallback(
    (tabId: string) => {
      dispatch({
        type: "WORKSPACE_ACTIVATE_TAB",
        payload: tabId,
      });
    },
    [dispatch],
  );

  const renameWorkspace = useCallback(
    (name: string) => {
      dispatch({
        type: "WORKSPACE_RENAME",
        payload: name,
      });
    },
    [dispatch],
  );

  return {

    workspace: workspace.workspace,

    session: workspace.session,

    tabs,

    activeTab,

    openTab,

    closeTab,

    activateTab,

    renameWorkspace,

  };

}
