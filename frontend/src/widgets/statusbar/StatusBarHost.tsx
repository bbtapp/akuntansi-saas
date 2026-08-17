import {
  ThemeSwitcher,
} from "@/shared/ui/molecules/ThemeSwitcher"

export function StatusBarHost() {
  return (
    <footer className="flex h-9 shrink-0 items-center justify-between gap-4 border-t border-border bg-background px-4 text-xs leading-none text-foreground lg:px-6">

      <span className="truncate">
        Workspace : Default
      </span>

      <span className="hidden sm:inline">
        Ready
      </span>

      <ThemeSwitcher
        variant="label"
      />

      <span className="shrink-0">
        v0.1.0
      </span>

    </footer>
  )
}
