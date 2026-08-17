import { getERPTemplate } from "../templates/erp-templates";
import type { StudioState } from "../types"

export const initialStudioState: StudioState = {
  explorer: {
    tree: [],
    expandedIds: [],
    selectedId: null,
    search: "",
  },

  inspector: {
    activeSection: null,
    selectedProperty: null,
    dirty: false,
    readonly: false,
  },

  preview: {
    components: getERPTemplate("sales-transaction").components,

    viewport: {
      width: 1440,
      height: 900,
    },

    canvas: {
      zoom: 100,
      offsetX: 0,
      offsetY: 0,
      showGrid: true,
      showRuler: true,
      snap: true,
    },

    device: "desktop",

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
