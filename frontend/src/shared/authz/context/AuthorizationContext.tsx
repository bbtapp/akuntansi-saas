import { createContext } from "react"

import type {
  Permission,
  Role,
} from "../contracts"

export interface AuthorizationContextValue {
  role: Role
  permissions: Permission[]

  can: (permission: Permission) => boolean

  canAny: (
    permissions: Permission[],
  ) => boolean

  canAll: (
    permissions: Permission[],
  ) => boolean
}

export const AuthorizationContext =
  createContext<AuthorizationContextValue | null>(
    null,
  )
