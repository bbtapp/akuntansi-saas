import {
  useTheme,
} from "@/shared/theme"

export function StatusBarHost() {
  const {
    mode,
    toggle,
  } = useTheme()

  return (
    <footer className="flex h-9 items-center justify-between border-t bg-background px-6 text-xs text-foreground">

      <span>
        Workspace : Default
      </span>

      <span>
        Ready
      </span>

      <button
        type="button"
        onClick={toggle}
        className="rounded px-2 py-1 transition-colors hover:bg-muted"
        aria-label={`Switch to ${
          mode === "light"
            ? "dark"
            : "light"
        } theme`}
      >
        {mode === "light"
          ? "Light Theme"
          : "Dark Theme"}
      </button>

      <span>
        v0.1.0
      </span>

    </footer>
  )
}
