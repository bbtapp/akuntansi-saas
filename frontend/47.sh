#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.47 — WORKSPACE DOMAIN CONTRACT FOUNDATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.47"
OUT="/tmp/patch00047"

rm -rf "$OUT"
mkdir -p "$OUT"

mkdir -p \
  "$BACKUP/contracts" \
  "$BACKUP/registry"


echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo
  echo "✗ Baseline TypeScript is not clean."
  exit 1
fi


echo
echo "[2/8] BACKUP"

backup_file() {
  local file="$1"
  local relative="${file#src/shared/workspace/}"
  local target="$BACKUP/$relative"

  mkdir -p "$(dirname "$target")"

  if [ -f "$file" ]; then
    cp "$file" "$target"
    echo "✓ backup $file"
  fi
}

backup_file \
  src/shared/workspace/contracts/Workspace.ts

backup_file \
  src/shared/workspace/contracts/WorkspaceContext.ts

backup_file \
  src/shared/workspace/contracts/WorkspaceProvider.ts

backup_file \
  src/shared/workspace/contracts/index.ts

backup_file \
  src/shared/workspace/registry/WorkspaceRegistry.ts

backup_file \
  src/shared/workspace/registry/index.ts


echo
echo "[3/8] WORKSPACE CONTRACT"

cat > \
src/shared/workspace/contracts/Workspace.ts <<'EOF'
export type WorkspaceId = string

export interface Workspace {
  readonly id: WorkspaceId
  readonly name: string
  readonly enabled: boolean
}
EOF

echo "✓ Workspace contract created"


echo
echo "[4/8] CONTEXT + PROVIDER CONTRACTS"

cat > \
src/shared/workspace/contracts/WorkspaceContext.ts <<'EOF'
import type {
  Workspace,
  WorkspaceId,
} from "./Workspace"

export interface WorkspaceContextValue {
  readonly workspaces: readonly Workspace[]
  readonly activeWorkspace: Workspace | null

  selectWorkspace(
    workspaceId: WorkspaceId,
  ): void
}
EOF


cat > \
src/shared/workspace/contracts/WorkspaceProvider.ts <<'EOF'
import type {
  PropsWithChildren,
} from "react"

import type {
  Workspace,
  WorkspaceId,
} from "./Workspace"

export interface WorkspaceProviderProps
  extends PropsWithChildren {
  readonly workspaces?: readonly Workspace[]
  readonly initialWorkspaceId?: WorkspaceId
}
EOF


cat > \
src/shared/workspace/contracts/index.ts <<'EOF'
export * from "./Workspace"
export * from "./WorkspaceContext"
export * from "./WorkspaceProvider"
EOF

echo "✓ WorkspaceContext contract created"
echo "✓ WorkspaceProvider contract created"
echo "✓ contracts barrel created"


echo
echo "[5/8] WORKSPACE REGISTRY"

cat > \
src/shared/workspace/registry/WorkspaceRegistry.ts <<'EOF'
import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

export class WorkspaceRegistry {
  private readonly workspaces =
    new Map<WorkspaceId, Workspace>()

  register(
    workspace: Workspace,
  ): void {
    if (this.workspaces.has(workspace.id)) {
      throw new Error(
        `Workspace already registered: ${workspace.id}`,
      )
    }

    this.workspaces.set(
      workspace.id,
      workspace,
    )
  }

  unregister(
    workspaceId: WorkspaceId,
  ): void {
    this.workspaces.delete(
      workspaceId,
    )
  }

  get(
    workspaceId: WorkspaceId,
  ): Workspace | undefined {
    return this.workspaces.get(
      workspaceId,
    )
  }

  has(
    workspaceId: WorkspaceId,
  ): boolean {
    return this.workspaces.has(
      workspaceId,
    )
  }

  list(): readonly Workspace[] {
    return Array.from(
      this.workspaces.values(),
    )
  }

  clear(): void {
    this.workspaces.clear()
  }
}
EOF


cat > \
src/shared/workspace/registry/index.ts <<'EOF'
export * from "./WorkspaceRegistry"
EOF

echo "✓ WorkspaceRegistry created"
echo "✓ registry barrel created"


echo
echo "[6/8] CONTRACT AUDIT"

echo
echo "===== Workspace ====="
cat src/shared/workspace/contracts/Workspace.ts

echo
echo "===== WorkspaceContext ====="
cat src/shared/workspace/contracts/WorkspaceContext.ts

echo
echo "===== WorkspaceProvider ====="
cat src/shared/workspace/contracts/WorkspaceProvider.ts

echo
echo "===== WorkspaceRegistry ====="
cat src/shared/workspace/registry/WorkspaceRegistry.ts

echo
echo "===== BARRELS ====="

cat src/shared/workspace/contracts/index.ts
cat src/shared/workspace/registry/index.ts

CONTRACT_EMPTY=$(
  find src/shared/workspace/contracts \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

REGISTRY_EMPTY=$(
  find src/shared/workspace/registry \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo
echo "Empty contract files : $CONTRACT_EMPTY"
echo "Empty registry files : $REGISTRY_EMPTY"


echo
echo "[7/8] TYPESCRIPT + BUILD GATE"

npx tsc -b --pretty false \
  > "$OUT/tsc-after.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-after.log" || true
)

BUILD_EXIT=0

npm run build \
  > "$OUT/build.log" 2>&1 ||
  BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

if [ "$TSC_ERRORS" -ne 0 ]; then
  echo
  echo "===== TYPESCRIPT ERRORS ====="
  cat "$OUT/tsc-after.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  echo
  echo "===== BUILD LOG ====="
  tail -n 100 "$OUT/build.log"
fi


echo
echo "[8/8] ISOLATION + RESULT"

ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

ENGINE_DOMAIN_IMPORTS=0

if [ -f "$ENGINE_FILE" ]; then
  ENGINE_DOMAIN_IMPORTS=$(
    grep -c -E \
      'shared/workspace|shared/workspaces|@/workspaces' \
      "$ENGINE_FILE" \
      2>/dev/null || true
  )
fi

[ -n "$ENGINE_DOMAIN_IMPORTS" ] ||
  ENGINE_DOMAIN_IMPORTS=0

LEGACY_CHANGED=0

if git status --short -- \
  src/shared/workspaces \
  src/workspaces \
  | grep -q .
then
  LEGACY_CHANGED=1
fi

PLATFORM_CHANGED=0

if git status --short -- \
  src/shared/platform \
  | grep -q .
then
  PLATFORM_CHANGED=1
fi


echo
echo "========================================"
echo " PATCH000.47 RESULT"
echo "========================================"

echo "Pre TypeScript errors  : $PRE_TSC_ERRORS"
echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo
echo "Empty contracts        : $CONTRACT_EMPTY"
echo "Empty registry         : $REGISTRY_EMPTY"
echo "Engine domain imports  : $ENGINE_DOMAIN_IMPORTS"
echo "Legacy status entries  : $LEGACY_CHANGED"
echo "Platform status entries: $PLATFORM_CHANGED"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$CONTRACT_EMPTY" -eq 0 ] &&
  echo "✓ WORKSPACE CONTRACTS IMPLEMENTED" ||
  echo "⚠ EMPTY WORKSPACE CONTRACTS REMAIN"

[ "$REGISTRY_EMPTY" -eq 0 ] &&
  echo "✓ WORKSPACE REGISTRY IMPLEMENTED" ||
  echo "⚠ EMPTY WORKSPACE REGISTRY REMAINS"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"

echo
echo "FOUNDATION CREATED:"
echo "  Workspace"
echo "  WorkspaceId"
echo "  WorkspaceContextValue"
echo "  WorkspaceProviderProps"
echo "  WorkspaceRegistry"

echo
echo "REGISTRY CAPABILITIES:"
echo "  register"
echo "  unregister"
echo "  get"
echo "  has"
echo "  list"
echo "  clear"

echo
echo "NOT INTENTIONALLY MODIFIED:"
echo "  WorkspaceService"
echo "  WorkspaceContext runtime"
echo "  WorkspaceProvider runtime"
echo "  useWorkspace"
echo "  workspace config"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  src/shared/workspaces"
echo "  src/workspaces"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

if \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$CONTRACT_EMPTY" -eq 0 ] && \
  [ "$REGISTRY_EMPTY" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ]
then

  echo
  echo "========================================"
  echo "✓ PATCH000.47 SUCCESS"
  echo
  echo "WORKSPACE CONTRACTS : READY"
  echo "WORKSPACE REGISTRY  : READY"
  echo "ENGINE INTEGRATION  : NOT STARTED"
  echo "========================================"

  echo
  echo "NEXT:"
  echo "PATCH000.48 — WORKSPACE SERVICE FOUNDATION"

fi

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.47 SELESAI"
echo "========================================"
