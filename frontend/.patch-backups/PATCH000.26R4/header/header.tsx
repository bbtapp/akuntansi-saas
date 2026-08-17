import {
  Bell,
  Moon,
  Search,
  Settings,
  UserCircle2,
} from "lucide-react"

import { WorkspaceSwitcher } from "@/widgets/workspace-switcher/workspace-switcher"
import { Input } from "@/components/ui/input"
import { Button } from "@/components/ui/button"

export function Header() {
  return (
    <header className="sticky top-0 z-50 flex h-16 items-center justify-between border-b border-slate-200 bg-white/90 px-8 backdrop-blur-md shadow-sm">

      <div className="flex items-center gap-8">

        <div className="flex items-center gap-4">

          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-blue-600 text-lg font-bold text-white">
            E
          </div>

          <div>
            <h1 className="text-base font-semibold">
              ERP Studio
            </h1>

            <p className="text-xs text-slate-500">
              Enterprise Platform • Workspace Ready
            </p>
          </div>

        </div>

        <WorkspaceSwitcher />

      </div>

      <div className="flex items-center gap-4">

        <div className="relative">

          <Search
            className="absolute left-3 top-1/2 -translate-y-1/2 text-slate-400"
            size={16}
          />

          <Input
            placeholder="Search menu, customer, invoice, product..."
            className="w-[420px] rounded-xl border-slate-300 bg-slate-50 pl-10 transition-all duration-200 focus-visible:border-blue-600 focus-visible:ring-blue-200"
          />

        </div>

        <Button
          variant="ghost"
          size="icon"
        >
          <Bell size={18} className="text-slate-600" />
        </Button>

        <Button
          variant="ghost"
          size="icon"
        >
          <Moon size={18} className="text-slate-600" />
        </Button>

        <Button
          variant="ghost"
          size="icon"
        >
          <Settings size={18} className="text-slate-600" />
        </Button>

        <Button
          variant="outline"
          className="gap-2 rounded-xl px-4 shadow-sm"
        >
          <UserCircle2 size={18} />
          Administrator • Super Admin
        </Button>

      </div>

    </header>
  )
}