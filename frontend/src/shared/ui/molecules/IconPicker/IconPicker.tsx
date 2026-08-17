import {
  BarChart3,
  Bell,
  Box,
  Building2,
  Calendar,
  ChartNoAxesCombined,
  ClipboardList,
  CreditCard,
  FileText,
  Folder,
  Grid2X2,
  Home,
  LayoutDashboard,
  Package,
  Search,
  Settings,
  ShoppingBag,
  ShoppingCart,
  Truck,
  User,
  Users,
  Wallet,
  X,
} from "lucide-react"

import type { LucideIcon } from "lucide-react"
import { useMemo, useState } from "react"

interface IconPickerProps {
  value: string
  onChange: (value: string) => void
}

const ICONS: Record<string, LucideIcon> = {
  LayoutDashboard,
  Home,
  ShoppingCart,
  ShoppingBag,
  Package,
  Box,
  Wallet,
  CreditCard,
  Users,
  User,
  Building2,
  BarChart3,
  ChartNoAxesCombined,
  ClipboardList,
  FileText,
  Folder,
  Grid2X2,
  Calendar,
  Bell,
  Truck,
  Settings,
}

export function IconPicker({
  value,
  onChange,
}: IconPickerProps) {
  const [open, setOpen] = useState(false)
  const [query, setQuery] = useState("")

  const filteredIcons = useMemo(() => {
    const keyword = query.trim().toLowerCase()

    if (!keyword) {
      return Object.entries(ICONS)
    }

    return Object.entries(ICONS).filter(
      ([name]) =>
        name.toLowerCase().includes(keyword),
    )
  }, [query])

  const SelectedIcon = value
    ? ICONS[value]
    : undefined

  function selectIcon(name: string) {
    onChange(name)
    setOpen(false)
    setQuery("")
  }

  return (
    <div className="relative">

      <button
        type="button"
        className="flex w-full items-center justify-between rounded-md border border-border bg-background px-3 py-2 text-left outline-none transition-colors hover:bg-muted focus:ring-2 focus:ring-ring"
        onClick={() => setOpen((current) => !current)}
      >

        <span className="flex min-w-0 items-center gap-2">

          {SelectedIcon ? (
            <SelectedIcon
              size={18}
              className="shrink-0"
            />
          ) : (
            <Grid2X2
              size={18}
              className="shrink-0 text-muted-foreground"
            />
          )}

          <span className="truncate text-sm">
            {value || "Pilih icon..."}
          </span>

        </span>

        {value ? (
          <span
            role="button"
            tabIndex={0}
            className="ml-2 rounded p-1 text-muted-foreground hover:bg-muted hover:text-foreground"
            onClick={(event) => {
              event.stopPropagation()
              onChange("")
            }}
            onKeyDown={(event) => {
              if (
                event.key === "Enter" ||
                event.key === " "
              ) {
                event.preventDefault()
                event.stopPropagation()
                onChange("")
              }
            }}
          >
            <X size={15} />
          </span>
        ) : null}

      </button>

      {open && (

        <div className="absolute left-0 top-full z-[80] mt-2 w-full min-w-[280px] rounded-xl border border-border bg-background p-3 shadow-2xl">

          <div className="relative mb-3">

            <Search
              size={16}
              className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground"
            />

            <input
              autoFocus
              value={query}
              onChange={(event) =>
                setQuery(event.target.value)
              }
              placeholder="Search icon..."
              className="w-full rounded-md border border-border bg-background py-2 pl-9 pr-3 text-sm outline-none focus:ring-2 focus:ring-ring"
            />

          </div>

          <div className="grid max-h-64 grid-cols-6 gap-1 overflow-y-auto">

            {filteredIcons.map(
              ([name, Icon]) => (
                <button
                  key={name}
                  type="button"
                  title={name}
                  className={[
                    "flex h-11 items-center justify-center rounded-md",
                    "transition-colors hover:bg-muted",
                    value === name
                      ? "bg-muted ring-2 ring-ring"
                      : "",
                  ].join(" ")}
                  onClick={() =>
                    selectIcon(name)
                  }
                >
                  <Icon size={19} />
                </button>
              ),
            )}

          </div>

          {filteredIcons.length === 0 && (
            <div className="py-6 text-center text-sm text-muted-foreground">
              Icon tidak ditemukan.
            </div>
          )}

        </div>

      )}

    </div>
  )
}
