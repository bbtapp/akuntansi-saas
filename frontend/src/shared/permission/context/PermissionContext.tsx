import { createContext } from "react"

import type { Permission } from "../contracts"

export interface PermissionContextValue {
  permissions: Permission[]
  can(permission: Permission): boolean
}

export const PermissionContext =
  createContext<PermissionContextValue | undefined>(
    undefined,
  )
