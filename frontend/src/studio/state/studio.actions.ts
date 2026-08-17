import type {
  Command,
  SelectionItem,
  SelectionMode,
  SelectionSource,
  WorkspaceTab,
} from "../types"

/*
 * StudioAction is the canonical event contract between
 * Studio UI/hooks and the Studio reducer.
 *
 * Keep payloads explicit. Do not collapse this into
 * { type: string; payload: unknown } because Studio
 * relies on discriminated unions for type safety.
 */
export type StudioAction =
  /*
   * Selection
   */
  | {
      type: "SELECT_ITEM"
      payload: {
        item: SelectionItem
        source: SelectionSource
      }
    }
  | {
      type: "CLEAR_SELECTION"
    }
  | {
      type: "TOGGLE_SELECTION"
      payload: SelectionItem
    }
  | {
      type: "SET_SELECTION_MODE"
      payload: SelectionMode
    }

  /*
   * Explorer
   */
  | {
      type: "SELECT_NODE"
      payload: string
    }
  | {
      type: "TOGGLE_NODE"
      payload: string
    }
  | {
      type: "SET_SEARCH"
      payload: string
    }

  /*
   * Inspector
   */
  | {
      type: "SET_INSPECTOR_SECTION"
      payload: string | null
    }
  | {
      type: "UPDATE_INSPECTOR_PROPERTY"
      payload: {
        propertyId: string
        value: unknown
      }
    }

  /*
   * Preview
   */
  | {
      type: "LOAD_PREVIEW_TEMPLATE"
      payload: {
        templateId: string
        components: import("../types").PreviewComponent[]
      }
    }
  | {
      type: "SET_PREVIEW_ZOOM"
      payload: number
    }
  | {
      type: "SET_PREVIEW_VIEWPORT"
      payload: {
        width: number
        height: number
      }
    }
  | {
      type: "ADD_LAYOUT_SECTION"
      payload: {
        columns: 1 | 2 | 3
      }
    }
  | {
      type: "SET_LAYOUT_COLUMNS"
      payload: {
        id: string
        columns: 1 | 2 | 3
      }
    }
  | {
      type: "SET_LAYOUT_GAP"
      payload: {
        id: string
        gap: number
      }
    }
  | {
      type: "SET_LAYOUT_PADDING"
      payload: {
        id: string
        padding: number
      }
    }
  | {
      type: "DELETE_PREVIEW_COMPONENT"
      payload: string
    }
  | {
      type: "RESIZE_PREVIEW_COMPONENT"
      payload: {
        id: string
        width: string
        height: string
      }
    }
  | {
      type: "DUPLICATE_PREVIEW_COMPONENT"
      payload: string
    }
  | {
      type: "MOVE_PREVIEW_COMPONENT"
      payload: {
        id: string
        direction: "up" | "down"
      }
    }  | {
      type: "MOVE_PREVIEW_COMPONENT_TO_LOCATION"
      payload: {
        id: string
        parentId: string | null
        insertBeforeId: string | null
        position:
          | "left"
          | "right"
          | "top"
          | "bottom"
          | "inside"
        targetId: string
      }
    }
  | {
      type: "ADD_PREVIEW_COMPONENT"
      payload: {
        type: string
        props: Record<string, unknown>
        parentId: string | null
        insertBeforeId?: string | null
        position?:
          | "top"
          | "bottom"
          | "left"
          | "right"
          | "inside"
      }
    }
  | {
      type: "DUPLICATE_PREVIEW_COMPONENT"
      payload: string
    }
  | {
      type: "DELETE_PREVIEW_COMPONENT"
      payload: string
    }
  | {
      type: "MOVE_PREVIEW_COMPONENT"
      payload: {
        id: string
        direction: "up" | "down"
      }
    }
  | {
      type: "SELECT_PREVIEW_COMPONENT"
      payload: string | null
    }
  | {
      type: "HOVER_PREVIEW_COMPONENT"
      payload: string | null
    }

  /*
   * Command
   */
  | {
      type: "EXECUTE_COMMAND"
      payload: Command
    }
  | {
      type: "UNDO_COMMAND"
    }
  | {
      type: "REDO_COMMAND"
    }

  /*
   * Workspace
   *
   * These actions preserve the current public hook API.
   * Workspace state migration to the canonical
   * multi-workspace model happens in a separate patch.
   */
  | {
      type: "WORKSPACE_OPEN_TAB"
      payload: WorkspaceTab
    }
  | {
      type: "WORKSPACE_CLOSE_TAB"
      payload: string
    }
  | {
      type: "WORKSPACE_ACTIVATE_TAB"
      payload: string
    }
  | {
      type: "WORKSPACE_RENAME"
      payload: string
    }
