import type {
  Workspace,
  WorkspaceSession,
  WorkspaceState,
  WorkspaceTab,
} from "../types"

const DEFAULT_WORKSPACE_ID = "default"

function createEmptySession(): WorkspaceSession {
  return {
    activeTabId: null,
    tabs: [],
    layout: {
      panels: [],
    },
  }
}

function getActiveWorkspaceId(
  state: WorkspaceState,
): string | null {
  return state.activeWorkspaceId
}

function getActiveSession(
  state: WorkspaceState,
): WorkspaceSession | null {
  const workspaceId = getActiveWorkspaceId(state)

  if (!workspaceId) {
    return null
  }

  return state.sessions[workspaceId] ?? null
}

function ensureActiveWorkspace(
  state: WorkspaceState,
): {
  state: WorkspaceState
  workspaceId: string
  session: WorkspaceSession
} {
  const currentId = state.activeWorkspaceId

  if (currentId) {
    const workspace =
      state.workspaces[currentId] ?? {
        id: currentId,
        name: "Workspace",
      }

    const session =
      state.sessions[currentId] ?? createEmptySession()

    const normalized: WorkspaceState = {
      ...state,

      workspaces: {
        ...state.workspaces,
        [currentId]: workspace,
      },

      sessions: {
        ...state.sessions,
        [currentId]: session,
      },
    }

    return {
      state: normalized,
      workspaceId: currentId,
      session,
    }
  }

  const workspace: Workspace = {
    id: DEFAULT_WORKSPACE_ID,
    name: "Default Workspace",
  }

  const session = createEmptySession()

  return {
    state: {
      ...state,

      activeWorkspaceId: DEFAULT_WORKSPACE_ID,

      workspaces: {
        ...state.workspaces,
        [DEFAULT_WORKSPACE_ID]: workspace,
      },

      sessions: {
        ...state.sessions,
        [DEFAULT_WORKSPACE_ID]: session,
      },
    },

    workspaceId: DEFAULT_WORKSPACE_ID,
    session,
  }
}

export function openTab(
  state: WorkspaceState,
  tab: WorkspaceTab,
): WorkspaceState {
  const ensured = ensureActiveWorkspace(state)

  const exists = ensured.session.tabs.some(
    (item) => item.id === tab.id,
  )

  const tabs = exists
    ? ensured.session.tabs
    : [...ensured.session.tabs, tab]

  return {
    ...ensured.state,

    sessions: {
      ...ensured.state.sessions,

      [ensured.workspaceId]: {
        ...ensured.session,
        tabs,
        activeTabId: tab.id,
      },
    },
  }
}

export function closeTab(
  state: WorkspaceState,
  tabId: string,
): WorkspaceState {
  const workspaceId = getActiveWorkspaceId(state)
  const session = getActiveSession(state)

  if (!workspaceId || !session) {
    return state
  }

  const closingIndex = session.tabs.findIndex(
    (tab) => tab.id === tabId,
  )

  if (closingIndex === -1) {
    return state
  }

  const closingTab = session.tabs[closingIndex]

  if (!closingTab.closable) {
    return state
  }

  const tabs = session.tabs.filter(
    (tab) => tab.id !== tabId,
  )

  let activeTabId = session.activeTabId

  if (session.activeTabId === tabId) {
    activeTabId =
      tabs[closingIndex]?.id ??
      tabs[closingIndex - 1]?.id ??
      null
  }

  return {
    ...state,

    sessions: {
      ...state.sessions,

      [workspaceId]: {
        ...session,
        tabs,
        activeTabId,
      },
    },
  }
}

export function activateTab(
  state: WorkspaceState,
  tabId: string,
): WorkspaceState {
  const workspaceId = getActiveWorkspaceId(state)
  const session = getActiveSession(state)

  if (!workspaceId || !session) {
    return state
  }

  const exists = session.tabs.some(
    (tab) => tab.id === tabId,
  )

  if (!exists) {
    return state
  }

  return {
    ...state,

    sessions: {
      ...state.sessions,

      [workspaceId]: {
        ...session,
        activeTabId: tabId,
      },
    },
  }
}

export function renameWorkspace(
  state: WorkspaceState,
  name: string,
): WorkspaceState {
  const workspaceId = getActiveWorkspaceId(state)

  if (!workspaceId) {
    return state
  }

  const workspace = state.workspaces[workspaceId]

  if (!workspace) {
    return state
  }

  return {
    ...state,

    workspaces: {
      ...state.workspaces,

      [workspaceId]: {
        ...workspace,
        name,
      },
    },
  }
}
