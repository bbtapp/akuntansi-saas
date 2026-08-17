import {
  Bell,
  Moon,
  Search,
  Settings,
  UserCircle2,
} from "lucide-react"

import {
  WorkspaceSwitcher,
} from "@/widgets/workspace-switcher/workspace-switcher"

import {
  Input,
} from "@/components/ui/input"

import {
  Button,
} from "@/components/ui/button"

import {
  useTheme,
} from "@/shared/theme"

export function Header() {
  const {
    mode,
    toggle,
  } = useTheme()

  return (
    <header className="sticky top-0 z-50 flex min-h-16 shrink-0 items-center gap-4 border-b border-border bg-background/95 px-4 text-foreground shadow-sm backdrop-blur-md lg:px-6">

      <div className="flex min-w-0 shrink items-center gap-3">

        <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-primary text-sm font-bold text-primary-foreground">
          E
        </div>

        <div className="hidden w-44 shrink-0 xl:block 2xl:w-52">

          <h1 className="truncate text-sm font-semibold leading-5">
            ERP Studio
          </h1>

          <p className="whitespace-nowrap text-xs leading-4 text-muted-foreground">
            Enterprise Platform
          </p>

        </div>

        <div className="shrink-0">
          <WorkspaceSwitcher />
        </div>

      </div>

      <div className="ml-auto flex min-w-0 items-center gap-1.5 lg:gap-2">

        <div className="relative hidden min-w-0 md:block md:w-48 lg:w-64 xl:w-80 2xl:w-[420px]">

          <Search
            className="absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground"
            size={16}
          />

          <Input
            placeholder="Search menu, customer, invoice, product..."
            className="w-full bg-background pl-9"
          />

        </div>

        <Button
          variant="ghost"
          size="icon"
          className="shrink-0"
          aria-label="Notifications"
        >
          <Bell size={18} />
        </Button>

        <Button
          variant="ghost"
          size="icon"
          className="shrink-0"
          onClick={toggle}
          aria-label={`Switch to ${
            mode === "light"
              ? "dark"
              : "light"
          } theme`}
        >
          <Moon size={18} />
        </Button>

        <Button
          variant="ghost"
          size="icon"
          className="hidden shrink-0 sm:inline-flex"
          aria-label="Settings"
        >
          <Settings size={18} />
        </Button>

        <Button
          variant="outline"
          className="hidden max-w-56 shrink-0 gap-2 rounded-xl px-3 shadow-sm xl:inline-flex"
        >
          <UserCircle2
            size={18}
            className="shrink-0"
          />

          <span className="truncate">
            Administrator • Super Admin
          </span>
        </Button>

      </div>

    </header>
  )
}
