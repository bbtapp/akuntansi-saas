import type { StudioState } from "../types"

export const initialStudioState: StudioState = {
  explorer: {
    nodes: [],
    selectedNodeId: null,
    expandedIds: [],
    search: "",
  },

  inspector: {
    sections: [],
    activeSection: null,
    selectedProperty: null,
    readonly: false,
    dirty: false,
  },

  preview: {
    canvas: {
      zoom: 1,
      viewport: {
        width: 1280,
        height: 720,
      },
    },
    selectedComponentId: null,
    hoveredComponentId: null,
  },

  selection: {
    current: null,
    previous: null,
    source: "system",
    mode: "single",
    items: [],
  },

  command: {
    current: null,
    history: {
      undoStack: [],
      redoStack: [],
    },
    executing: false,
  },

  event: {
    publishing: false,
    subscriptions: [],
  },

  workspace: {
    activeWorkspaceId: null,
    workspaces: {},
    sessions: {},
  },

  activePanel: "explorer",

  dirty: false,
}
