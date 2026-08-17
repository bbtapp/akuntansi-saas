import {
  useCallback,
  useMemo,
} from "react"

import { useStudio } from "./useStudio"

import type {
  WorkspaceSession,
  WorkspaceTab,
} from "../types"

const EMPTY_SESSION: WorkspaceSession = {
  activeTabId: null,
  tabs: [],
  layout: {
    panels: [],
  },
}

export function useWorkspace() {
  const { state, dispatch } = useStudio()

  const workspaceState = state.workspace

  const workspace = useMemo(() => {
    const workspaceId =
      workspaceState.activeWorkspaceId

    if (!workspaceId) {
      return null
    }

    return (
      workspaceState.workspaces[workspaceId] ??
      null
    )
  }, [
    workspaceState.activeWorkspaceId,
    workspaceState.workspaces,
  ])

  const session = useMemo(() => {
    const workspaceId =
      workspaceState.activeWorkspaceId

    if (!workspaceId) {
      return EMPTY_SESSION
    }

    return (
      workspaceState.sessions[workspaceId] ??
      EMPTY_SESSION
    )
  }, [
    workspaceState.activeWorkspaceId,
    workspaceState.sessions,
  ])

  const tabs = session.tabs

  const activeTab = useMemo(
    () =>
      tabs.find(
        (tab) =>
          tab.id === session.activeTabId,
      ) ?? null,
    [tabs, session.activeTabId],
  )

  const openTab = useCallback(
    (tab: WorkspaceTab) => {
      dispatch({
        type: "WORKSPACE_OPEN_TAB",
        payload: tab,
      })
    },
    [dispatch],
  )

  const closeTab = useCallback(
    (tabId: string) => {
      dispatch({
        type: "WORKSPACE_CLOSE_TAB",
        payload: tabId,
      })
    },
    [dispatch],
  )

  const activateTab = useCallback(
    (tabId: string) => {
      dispatch({
        type: "WORKSPACE_ACTIVATE_TAB",
        payload: tabId,
      })
    },
    [dispatch],
  )

  const renameWorkspace = useCallback(
    (name: string) => {
      dispatch({
        type: "WORKSPACE_RENAME",
        payload: name,
      })
    },
    [dispatch],
  )

  return {
    workspace,
    session,
    tabs,
    activeTab,

    openTab,
    closeTab,
    activateTab,
    renameWorkspace,
  }
}
