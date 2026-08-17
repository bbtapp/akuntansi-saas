import type { ReactNode } from "react"

import { LayoutProvider } from "@/shared/layouts"
import { NavigationProvider } from "@/shared/navigation"
import { PermissionProvider } from "@/shared/permission"

interface LegacyPlatformCompositionProps {
  children: ReactNode
}

export function LegacyPlatformComposition({
  children,
}: LegacyPlatformCompositionProps) {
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
