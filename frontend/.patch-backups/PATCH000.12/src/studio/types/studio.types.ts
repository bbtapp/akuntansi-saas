import type { Dispatch } from "react";

import type { StudioAction } from "../state/studio.actions";

import type { ExplorerState } from "./explorer.types";
import type { InspectorState } from "./inspector.types";
import type { PreviewState } from "./preview.types";
import type { SelectionState } from "./selection.types";

export interface StudioState {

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
