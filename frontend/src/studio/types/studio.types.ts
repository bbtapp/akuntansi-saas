import type { WorkspaceState } from "./workspace.types"
import type { EventState } from "./event.types"
import type { CommandState } from "./command.types"
import type { Dispatch } from "react";

import type { StudioAction } from "../state/studio.actions";

import type { ExplorerState } from "./explorer.types";
import type { InspectorState } from "./inspector.types";
import type { PreviewState } from "./preview.types";
import type { SelectionState } from "./selection.types";

export interface StudioState {
  command: CommandState;
  event: EventState;
  workspace: WorkspaceState;

  explorer: ExplorerState;

  inspector: InspectorState;

  preview: PreviewState;

  selection: SelectionState;

  activePanel: string;

  dirty: boolean;

}

export interface StudioContextValue {

  state: StudioState;

  dispatch: Dispatch<StudioAction>;

}
