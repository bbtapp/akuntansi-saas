#!/usr/bin/env bash

echo "========================================"
echo " PATCH000.18F — AUTHORIZATION FOUNDATION"
echo "========================================"

ROOT="/workspaces/akuntansi-saas/frontend"
cd "$ROOT" || exit 1

BACKUP=".patch-backups/PATCH000.18F"

CONTEXT="src/shared/authz/context/AuthorizationContext.tsx"
HOOK="src/shared/authz/hooks/useAuthorization/useAuthorization.ts"
PROVIDER="src/shared/authz/providers/AuthorizationProvider/AuthorizationProvider.tsx"

mkdir -p "$BACKUP/context"
mkdir -p "$BACKUP/hooks"
mkdir -p "$BACKUP/providers"

echo
echo "[1/7] BACKUP"

cp "$CONTEXT" "$BACKUP/context/AuthorizationContext.tsx" 2>/dev/null || true
cp "$HOOK" "$BACKUP/hooks/useAuthorization.ts" 2>/dev/null || true
cp "$PROVIDER" "$BACKUP/providers/AuthorizationProvider.tsx" 2>/dev/null || true

echo "✓ backup selesai"


echo
echo "[2/7] AUTHORIZATION CONTEXT"

cat > "$CONTEXT" <<'EOF'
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
EOF

echo "✓ AuthorizationContext created"


echo
echo "[3/7] USE AUTHORIZATION"

cat > "$HOOK" <<'EOF'
import { useContext } from "react"

import {
  AuthorizationContext,
} from "../../context"

export function useAuthorization() {
  const context =
    useContext(AuthorizationContext)

  if (!context) {
    throw new Error(
      "useAuthorization must be used within AuthorizationProvider",
    )
  }

  return context
}
EOF

echo "✓ useAuthorization created"


echo
echo "[4/7] AUTHORIZATION PROVIDER"

cat > "$PROVIDER" <<'EOF'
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
EOF

echo "✓ AuthorizationProvider created"


echo
echo "[5/7] VERIFY FILES"

echo
echo "--- AuthorizationContext ---"
sed -n '1,220p' "$CONTEXT"

echo
echo "--- useAuthorization ---"
sed -n '1,220p' "$HOOK"

echo
echo "--- AuthorizationProvider ---"
sed -n '1,280p' "$PROVIDER"


echo
echo "[6/7] TYPESCRIPT"

npx tsc -b --pretty false 2>&1 \
  | tee /tmp/patch00018f-tsc.log || true

TOTAL=$(
  grep -c 'error TS' \
    /tmp/patch00018f-tsc.log || true
)

AUTHZ=$(
  grep -c '^src/shared/authz/.*error TS' \
    /tmp/patch00018f-tsc.log || true
)

STUDIO=$(
  grep -c '^src/studio/.*error TS' \
    /tmp/patch00018f-tsc.log || true
)


echo
echo "[7/7] BUILD GATE"

BUILD_EXIT=99

if [ "$TOTAL" -eq 0 ]; then

  echo "✓ TypeScript clean"
  echo "Running production build..."

  npm run build 2>&1 \
    | tee /tmp/patch00018f-build.log

  BUILD_EXIT=${PIPESTATUS[0]}

else

  echo "Build skipped."
  echo "TypeScript masih memiliki error."

fi


echo
echo "========================================"
echo " PATCH000.18F RESULT"
echo "========================================"

echo "TypeScript errors : $TOTAL"
echo "Authz errors      : $AUTHZ"
echo "Studio errors     : $STUDIO"
echo "Build exit        : $BUILD_EXIT"

echo
echo "----------------------------------------"

if [ "$TOTAL" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT HAS $TOTAL ERROR(S)"
fi

if [ "$AUTHZ" -eq 0 ]; then
  echo "✓ AUTHZ CLEAN"
else
  echo "⚠ AUTHZ HAS $AUTHZ ERROR(S)"
fi

if [ "$STUDIO" -eq 0 ]; then
  echo "✓ STUDIO CLEAN"
else
  echo "⚠ STUDIO REGRESSION: $STUDIO ERROR(S)"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ BUILD CLEAN"
elif [ "$BUILD_EXIT" -eq 99 ]; then
  echo "○ BUILD SKIPPED"
else
  echo "⚠ BUILD FAILED: $BUILD_EXIT"
fi

echo
echo "========================================"

if [ "$TOTAL" -eq 0 ] && \
   [ "$STUDIO" -eq 0 ] && \
   [ "$BUILD_EXIT" -eq 0 ]; then

  echo "✓ PATCH000.18F SUCCESS"
  echo "✓ AUTHORIZATION FOUNDATION ACTIVE"
  echo "✓ TYPESCRIPT = 0"
  echo "✓ STUDIO = 0"
  echo "✓ PRODUCTION BUILD = CLEAN"

else

  echo "PATCH000.18F requires analysis."

fi

echo "========================================"
echo " PATCH000.18F SELESAI"
echo "========================================"

