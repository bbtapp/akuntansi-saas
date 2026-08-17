import type { ReactNode } from "react"

import { Header } from "@/widgets/header/header" // Single Source of Truth
import { Sidebar } from "@/widgets/sidebar/sidebar"
import { StatusBarHost } from "@/widgets/statusbar"

type AppShellProps = {
  children: ReactNode
}

export function AppShell({ children }: AppShellProps) {
  return (
    <div className="flex h-screen overflow-hidden bg-gradient-to-br from-slate-100 via-slate-50 to-slate-200">
      <Sidebar />

      <div className="flex flex-1 flex-col overflow-hidden">
        <Header />

        <main className="flex-1 overflow-auto p-8">
          <div className="mx-auto w-full max-w-[1600px] rounded-2xl border border-slate-200 bg-white p-8 shadow-sm transition-all duration-300">
            {children}
          </div>
        </main>

        <StatusBarHost />
      </div>
    </div>
  )
}