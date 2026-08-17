import type {
  SelectionItem,
  SelectionMode,
  SelectionSource,
  SelectionState,
} from "../types";

export function selectItem(
  state: SelectionState,
  item: SelectionItem,
  source: SelectionSource,
): SelectionState {

  return {
    ...state,
    previous: state.current,
    current: item,
    source,
    mode: "single",
    items: [item],
  };

}

export function clearSelection(
  state: SelectionState,
): SelectionState {

  return {
    ...state,
    previous: state.current,
    current: null,
    mode: "single",
    items: [],
  };

}

export function addSelection(
  state: SelectionState,
  item: SelectionItem,
): SelectionState {

  if (state.items.some(i => i.id === item.id)) {
    return state;
  }

  return {
    ...state,
    current: item,
    mode: "multiple",
    items: [...state.items, item],
  };

}

export function removeSelection(
  state: SelectionState,
  id: string,
): SelectionState {

  const items = state.items.filter(
    item => item.id !== id,
  );

  return {
    ...state,
    current: items.at(-1) ?? null,
    mode:
      items.length > 1
        ? "multiple"
        : "single",
    items,
  };

}

export function toggleSelection(
  state: SelectionState,
  item: SelectionItem,
): SelectionState {

  const exists = state.items.some(
    i => i.id === item.id,
  );

  return exists
    ? removeSelection(state, item.id)
    : addSelection(state, item);

}

export function setSelectionMode(
  state: SelectionState,
  mode: SelectionMode,
): SelectionState {

  return {
    ...state,
    mode,
  };

}
