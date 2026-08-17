export type SelectionSource =
  | "explorer"
  | "preview"
  | "inspector"
  | "toolbar"
  | "shortcut"
  | "system";

export type SelectionMode =
  | "single"
  | "multiple"
  | "range";

export interface SelectionItem {

  id: string;

  type: string;

  kind?: string;

}

export interface SelectionState {

  current: SelectionItem | null;

  previous: SelectionItem | null;

  source: SelectionSource;

  mode: SelectionMode;

  items: SelectionItem[];

}
