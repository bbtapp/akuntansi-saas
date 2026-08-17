import { useMemo, useState } from "react"
import type { ReactNode } from "react"
import { useBreakpoint } from "../../hooks"
import { LayoutContext } from "../../context"
import type { LayoutContextValue } from "../../contracts"

interface LayoutProviderProps {
  children: ReactNode
}

export function LayoutProvider({
  children,
}: LayoutProviderProps) {
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false)
  const [drawerOpen, setDrawerOpen] = useState(false)
  const viewport = useBreakpoint()
  const value = useMemo<LayoutContextValue>(
    () => ({
      sidebarCollapsed,
      drawerOpen,
      viewport,

      toggleSidebar() {
        setSidebarCollapsed((prev) => !prev)
      },

      openDrawer() {
        setDrawerOpen(true)
      },

      closeDrawer() {
        setDrawerOpen(false)
      },
    }),
    [sidebarCollapsed, drawerOpen],
  )

  return (
    <LayoutContext.Provider value={value}>
      {children}
    </LayoutContext.Provider>
  )
}
