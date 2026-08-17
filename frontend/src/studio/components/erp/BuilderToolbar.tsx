import { useEffect } from "react";

import { useStudio } from "../../hooks/useStudio";

export function BuilderToolbar() {
  const { state, dispatch } = useStudio();

  const selected =
    state.preview.selectedComponentId;

  useEffect(() => {
    function handleKeyboard(
      event: KeyboardEvent,
    ) {
      const target =
        event.target as HTMLElement | null;

      if (
        target?.closest(
          "input, textarea, select, [contenteditable=true]",
        )
      ) {
        return;
      }

      if (
        !state.preview.selectedComponentId
      ) {
        return;
      }

      if (
        event.key === "Delete" ||
        event.key === "Backspace"
      ) {
        event.preventDefault();

        dispatch({
          type:
            "DELETE_PREVIEW_COMPONENT",
          payload:
            state.preview.selectedComponentId,
        });

        return;
      }

      if (
        event.key.toLowerCase() === "d" &&
        (event.ctrlKey || event.metaKey)
      ) {
        event.preventDefault();

        dispatch({
          type:
            "DUPLICATE_PREVIEW_COMPONENT",
          payload:
            state.preview.selectedComponentId,
        });
      }
    }

    window.addEventListener(
      "keydown",
      handleKeyboard,
    );

    return () => {
      window.removeEventListener(
        "keydown",
        handleKeyboard,
      );
    };
  }, [
    dispatch,
    state.preview.selectedComponentId,
  ]);

  function duplicate() {
    if (!selected) return;

    dispatch({
      type: "DUPLICATE_PREVIEW_COMPONENT",
      payload: selected,
    });
  }

  function remove() {
    if (!selected) return;

    dispatch({
      type: "DELETE_PREVIEW_COMPONENT",
      payload: selected,
    });
  }

  function move(
    direction: "up" | "down",
  ) {
    if (!selected) return;

    dispatch({
      type: "MOVE_PREVIEW_COMPONENT",
      payload: {
        id: selected,
        direction,
      },
    });
  }

  return (
    <div className="flex items-center gap-1 border-b bg-background px-3 py-1.5">
      <span className="mr-2 text-[10px] font-semibold text-muted-foreground">
        BUILDER
      </span>

      <button
        type="button"
        disabled={!selected}
        onClick={() => move("up")}
        className="rounded-md border px-2 py-1 text-xs disabled:opacity-40"
      >
        ↑
      </button>

      <button
        type="button"
        disabled={!selected}
        onClick={() => move("down")}
        className="rounded-md border px-2 py-1 text-xs disabled:opacity-40"
      >
        ↓
      </button>

      <button
        type="button"
        disabled={!selected}
        onClick={duplicate}
        className="rounded-md border px-2 py-1 text-xs disabled:opacity-40"
      >
        Duplicate
      </button>

      <button
        type="button"
        disabled={!selected}
        onClick={remove}
        className="rounded-md border px-2 py-1 text-xs text-destructive disabled:opacity-40"
      >
        Delete
      </button>

      {selected && (
        <span className="ml-auto text-[10px] text-muted-foreground">
          Selected: {selected}
        </span>
      )}
    </div>
  );
}
