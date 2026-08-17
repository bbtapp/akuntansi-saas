import type { ReactNode } from "react"

import { LayoutProvider } from "@/shared/layouts"
import { NavigationProvider } from "@/shared/navigation"
import { PermissionProvider } from "@/shared/permission"

interface PlatformProviderProps {
  children: ReactNode
}

export function PlatformProvider({
  children,
}: PlatformProviderProps) {
  return (
    <LayoutProvider>
      <PermissionProvider>
        <NavigationProvider>
          {children}
        </NavigationProvider>
      </PermissionProvider>
    </LayoutProvider>
  )
}
