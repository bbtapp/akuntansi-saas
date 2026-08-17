import type { WorkspaceState } from "../types";

import {
  loadWorkspaceSession,
  saveWorkspaceSession,
} from "../persistence/workspace-storage";

export function restoreWorkspace(
  state: WorkspaceState,
): WorkspaceState {

  const session = loadWorkspaceSession();

  if (!session) {
    return state;
  }

  return {
    ...state,
    session,
  };

}

export function persistWorkspace(
  state: WorkspaceState,
): void {

  saveWorkspaceSession(
    state.session,
  );

}
