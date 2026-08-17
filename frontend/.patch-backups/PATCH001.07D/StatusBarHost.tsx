import {
  useTheme,
} from "@/shared/theme"

export function StatusBarHost() {
  const {
    mode,
    toggle,
  } = useTheme()

  return (
    <footer className="flex h-9 shrink-0 items-center justify-between gap-4 border-t border-border bg-background px-4 text-xs leading-none text-foreground lg:px-6">

      <span className="truncate">
        Workspace : Default
      </span>

      <span className="hidden sm:inline">
        Ready
      </span>

      <button
        type="button"
        onClick={toggle}
        className="shrink-0 rounded px-2 py-1.5 transition-colors hover:bg-muted"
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

      <span className="shrink-0">
        v0.1.0
      </span>

    </footer>
  )
}
