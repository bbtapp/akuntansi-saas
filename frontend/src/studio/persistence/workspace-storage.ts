import type { WorkspaceSession } from "../types";

const STORAGE_KEY = "studio.workspace.session";

export function loadWorkspaceSession(): WorkspaceSession | null {

  try {

    const raw = localStorage.getItem(STORAGE_KEY);

    if (!raw) {
      return null;
    }

    return JSON.parse(raw) as WorkspaceSession;

  } catch {

    return null;

  }

}

export function saveWorkspaceSession(
  session: WorkspaceSession,
): void {

  try {

    localStorage.setItem(
      STORAGE_KEY,
      JSON.stringify(session),
    );

  } catch {

    // ignore persistence errors

  }

}

export function clearWorkspaceSession(): void {

  try {

    localStorage.removeItem(STORAGE_KEY);

  } catch {

    // ignore persistence errors

  }

}
