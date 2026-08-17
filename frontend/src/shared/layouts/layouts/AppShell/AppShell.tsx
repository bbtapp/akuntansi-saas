import type { ReactNode } from "react"

import { LayoutProvider } from "../../providers"
import { NavigationProvider } from "@/shared/navigation"
import { Header } from "./components/Header"
import { Sidebar } from "./components/Sidebar"

import { AuthorizationProvider } from "@/shared/authz";
import { Main } from "./components/Main"

interface AppShellProps {
  children: ReactNode
}

export function AppShell({
  children,
}: AppShellProps) {
  return (
    <LayoutProvider>
  <AuthorizationProvider>
    <NavigationProvider>
      <div className="flex h-screen overflow-hidden">
        <Sidebar />

        <div className="flex flex-1 flex-col">
          <Header />

          <Main>
            {children}
          </Main>
        </div>
      </div>
      </NavigationProvider>
      </AuthorizationProvider>
    </LayoutProvider>
  )
}
