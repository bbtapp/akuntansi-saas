import type {
  Workspace,
  WorkspaceState,
} from "../types"

import {
  loadWorkspaceSession,
  saveWorkspaceSession,
} from "../persistence/workspace-storage"

const DEFAULT_WORKSPACE_ID = "default"

export function restoreWorkspace(
  state: WorkspaceState,
): WorkspaceState {
  const session = loadWorkspaceSession()

  if (!session) {
    return state
  }

  const workspaceId =
    state.activeWorkspaceId ??
    DEFAULT_WORKSPACE_ID

  const workspace: Workspace =
    state.workspaces[workspaceId] ?? {
      id: workspaceId,
      name:
        workspaceId === DEFAULT_WORKSPACE_ID
          ? "Default Workspace"
          : "Workspace",
    }

  return {
    ...state,

    activeWorkspaceId: workspaceId,

    workspaces: {
      ...state.workspaces,
      [workspaceId]: workspace,
    },

    sessions: {
      ...state.sessions,
      [workspaceId]: session,
    },
  }
}

export function persistWorkspace(
  state: WorkspaceState,
): void {
  const workspaceId = state.activeWorkspaceId

  if (!workspaceId) {
    return
  }

  const session = state.sessions[workspaceId]

  if (!session) {
    return
  }

  saveWorkspaceSession(session)
}
