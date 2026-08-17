import { useCallback, useMemo } from "react";

import { useStudio } from "./useStudio";

import type {
  SelectionItem,
  SelectionMode,
  SelectionSource,
} from "../types";

export function useSelection() {

  const { state, dispatch } = useStudio();

  const selection = state.selection;

  const isEmpty = useMemo(
    () => selection.items.length === 0,
    [selection.items],
  );

  const isSingle = useMemo(
    () => selection.mode === "single",
    [selection.mode],
  );

  const isMultiple = useMemo(
    () => selection.mode === "multiple",
    [selection.mode],
  );

  const isSelected = useCallback(

    (id: string) => {

      return selection.items.some(
        item => item.id === id,
      );

    },

    [selection.items],

  );

  const select = useCallback(

    (
      item: SelectionItem,
      source: SelectionSource,
    ) => {

      dispatch({
        type: "SELECT_ITEM",
        payload: {
          item,
          source,
        },
      });

    },

    [dispatch],

  );

  const clear = useCallback(

    () => {

      dispatch({
        type: "CLEAR_SELECTION",
      });

    },

    [dispatch],

  );

  const toggle = useCallback(

    (item: SelectionItem) => {

      dispatch({
        type: "TOGGLE_SELECTION",
        payload: item,
      });

    },

    [dispatch],

  );

  const setMode = useCallback(

    (mode: SelectionMode) => {

      dispatch({
        type: "SET_SELECTION_MODE",
        payload: mode,
      });

    },

    [dispatch],

  );

  return {

    current: selection.current,

    previous: selection.previous,

    source: selection.source,

    mode: selection.mode,

    items: selection.items,

    isEmpty,

    isSingle,

    isMultiple,

    isSelected,

    select,

    clear,

    toggle,

    setMode,

  };

}
