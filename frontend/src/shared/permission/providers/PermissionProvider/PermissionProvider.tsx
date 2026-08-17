import type { ReactNode } from "react"

import { permissions } from "../../config"
import { PermissionContext } from "../../context"

interface PermissionProviderProps {
  children: ReactNode
}

export function PermissionProvider({
  children,
}: PermissionProviderProps) {

  function can(permission: string) {
    return permissions.includes(permission)
  }

  return (
    <PermissionContext.Provider
      value={{
        permissions,
        can,
      }}
    >
      {children}
    </PermissionContext.Provider>
  )
}
