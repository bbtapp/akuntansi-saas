import type {
  SelectionItem,
  SelectionMode,
  SelectionSource,
} from "../types";

export type StudioAction =
  | {
      type: "SELECT_ITEM";
      payload: {
        item: SelectionItem;
        source: SelectionSource;
      };
    }
  | {
      type: "CLEAR_SELECTION";
    }
  | {
      type: "TOGGLE_SELECTION";
      payload: SelectionItem;
    }
  | {
      type: "SET_SELECTION_MODE";
      payload: SelectionMode;
    };
