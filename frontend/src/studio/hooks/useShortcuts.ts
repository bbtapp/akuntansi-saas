import { useEffect } from "react";
import { useCommand } from "./useCommand";

export function useShortcuts() {

  const {
    undo,
    redo,
    canUndo,
    canRedo,
  } = useCommand();

  useEffect(() => {

    function onKeyDown(event: KeyboardEvent) {

      const modifier = event.ctrlKey || event.metaKey;

      if (!modifier) {
        return;
      }

      const key = event.key.toLowerCase();

      // Undo
      if (key === "z" && !event.shiftKey) {

        if (canUndo) {

          event.preventDefault();

          undo();

        }

        return;
      }

      // Redo (Ctrl+Shift+Z)

      if (key === "z" && event.shiftKey) {

        if (canRedo) {

          event.preventDefault();

          redo();

        }

        return;
      }

      // Redo (Ctrl+Y)

      if (key === "y") {

        if (canRedo) {

          event.preventDefault();

          redo();

        }

      }

    }

    window.addEventListener(
      "keydown",
      onKeyDown,
    );

    return () =>
      window.removeEventListener(
        "keydown",
        onKeyDown,
      );

  }, [
    undo,
    redo,
    canUndo,
    canRedo,
  ]);

}
