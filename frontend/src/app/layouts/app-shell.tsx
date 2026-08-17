import type { ReactNode } from "react"

import { Header } from "@/widgets/header/header" // Single Source of Truth
import { Sidebar } from "@/widgets/sidebar/sidebar"
import { StatusBarHost } from "@/widgets/statusbar"

type AppShellProps = {
  children: ReactNode
}

export function AppShell({ children }: AppShellProps) {
  return (
    <div className="flex h-screen overflow-hidden bg-background text-foreground">
      <Sidebar />

      <div className="flex flex-1 flex-col overflow-hidden">
        <Header />

        <main className="flex-1 overflow-auto p-8">
          <div className="mx-auto w-full max-w-[1600px] rounded-2xl border border-border bg-card p-6 text-card-foreground shadow-sm transition-all duration-300 lg:p-8">
            {children}
          </div>
        </main>

        <StatusBarHost />
      </div>
    </div>
  )
}