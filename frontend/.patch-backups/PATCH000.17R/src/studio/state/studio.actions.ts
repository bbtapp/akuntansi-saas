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
   * Preview
   */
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
