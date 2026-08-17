import type {
  PropsWithChildren,
} from "react"

import {
  AuthorizationContext,
} from "../../context"

import {
  roles,
} from "../../config"

import type {
  Permission,
  Role,
} from "../../contracts"

export interface AuthorizationProviderProps
  extends PropsWithChildren {
  role?: Role
}

function resolveDefaultRole(): Role {
  const admin =
    roles.find(
      (role) => role.id === "admin",
    )

  if (admin) {
    return admin
  }

  const firstRole = roles[0]

  if (firstRole) {
    return firstRole
  }

  return {
    id: "anonymous",
    name: "Anonymous",
    permissions: [],
  }
}

export function AuthorizationProvider({
  children,
  role = resolveDefaultRole(),
}: AuthorizationProviderProps) {
  const permissions =
    role.permissions

  const can = (
    permission: Permission,
  ): boolean => {
    return (
      permissions.includes("*") ||
      permissions.includes(permission)
    )
  }

  const canAny = (
    requiredPermissions: Permission[],
  ): boolean => {
    return requiredPermissions.some(
      (permission) => can(permission),
    )
  }

  const canAll = (
    requiredPermissions: Permission[],
  ): boolean => {
    return requiredPermissions.every(
      (permission) => can(permission),
    )
  }

  return (
    <AuthorizationContext.Provider
      value={{
        role,
        permissions,
        can,
        canAny,
        canAll,
      }}
    >
      {children}
    </AuthorizationContext.Provider>
  )
}
