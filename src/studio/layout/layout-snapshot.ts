import type {
  LayoutState,
} from "./layout.types";

export interface LayoutSnapshot {

  version: string;

  timestamp: number;

  layout: LayoutState;

}

export function exportLayout(
  layout: LayoutState,
): LayoutSnapshot {

  return {

    version: "1.0.0",

    timestamp: Date.now(),

    layout,

  };

}

export function importLayout(
  snapshot: LayoutSnapshot,
): LayoutState {

  return snapshot.layout;

}
