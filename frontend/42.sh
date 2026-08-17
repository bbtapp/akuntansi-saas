#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.42 — WORKSPACE ENGINE ADAPTER"
echo "========================================"

BACKUP=".patch-backups/PATCH000.42"
OUT="/tmp/patch00042"

rm -rf "$OUT"
mkdir -p \
  "$OUT" \
  "$BACKUP/bootstrap" \
  "$BACKUP/engines"

echo
echo "[1/9] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

TSC_BEFORE=$(
  grep -c 'error TS' "$OUT/tsc-before.log" || true
)

HTTP_BEFORE=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_BEFORE" ] || HTTP_BEFORE="000"

echo "TypeScript errors : $TSC_BEFORE"
echo "Dev HTTP status   : $HTTP_BEFORE"

if [ "$TSC_BEFORE" -ne 0 ]; then
  echo "✗ Baseline TypeScript dirty"
  exit 1
fi


echo
echo "[2/9] BACKUP"

cp \
  src/shared/platform/bootstrap/defaultManifests.ts \
  "$BACKUP/bootstrap/defaultManifests.ts"

cp \
  src/shared/platform/engines/index.ts \
  "$BACKUP/engines/index.ts"

echo "✓ production files backed up"


echo
echo "[3/9] CREATE WORKSPACE ENGINE"

mkdir -p \
  src/shared/platform/engines/workspace

cat > \
src/shared/platform/engines/workspace/WorkspaceEngine.ts <<'EOF'
import type {
  Engine,
} from "../../contracts"

export class WorkspaceEngine
  implements Engine {

  readonly id = "workspace"

  readonly name = "Workspace Engine"

  private initialized = false

  get isInitialized(): boolean {
    return this.initialized
  }

  initialize(): void {
    if (this.initialized) {
      return
    }

    this.initialized = true
  }

  dispose(): void {
    if (!this.initialized) {
      return
    }

    this.initialized = false
  }
}
EOF

cat > \
src/shared/platform/engines/workspace/index.ts <<'EOF'
export * from "./WorkspaceEngine"
EOF

echo "✓ WorkspaceEngine created"


echo
echo "[4/9] EXPORT WORKSPACE ENGINE"

cat > src/shared/platform/engines/index.ts <<'EOF'
export * from "./core"
export * from "./workspace"
EOF

echo "✓ WorkspaceEngine exported"


echo
echo "[5/9] ACTIVATE WORKSPACE MANIFEST"

cat > \
src/shared/platform/bootstrap/defaultManifests.ts <<'EOF'
import {
  CoreEngine,
  WorkspaceEngine,
} from "../engines"

import type {
  EngineManifest,
} from "../manifests"

export const defaultManifests:
  EngineManifest[] = [
    {
      id: "core",
      name: "Core Engine",
      version: "1.0.0",
      description:
        "Platform core lifecycle engine",
      enabled: true,
      dependsOn: [],
      engine: new CoreEngine(),
    },
    {
      id: "workspace",
      name: "Workspace Engine",
      version: "1.0.0",
      description:
        "Platform workspace lifecycle engine",
      enabled: true,
      dependsOn: [
        "core",
      ],
      engine: new WorkspaceEngine(),
    },
  ]
EOF

echo "✓ Workspace manifest activated"


echo
echo "[6/9] CONTRACT VERIFY"

echo
echo "--- WorkspaceEngine ---"

cat \
  src/shared/platform/engines/workspace/WorkspaceEngine.ts

echo
echo "--- default manifests ---"

cat \
  src/shared/platform/bootstrap/defaultManifests.ts

WORKSPACE_ID=$(
  grep -c \
    'readonly id = "workspace"' \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    || true
)

WORKSPACE_MANIFEST=$(
  grep -c \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

CORE_DEP=$(
  grep -A12 \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    | grep -c '"core"' \
    || true
)

echo
echo "Workspace engine id : $WORKSPACE_ID"
echo "Workspace manifests : $WORKSPACE_MANIFEST"
echo "Core dependency     : $CORE_DEP"


echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc -b --pretty false \
  > "$OUT/tsc-after.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/tsc-after.log" || true
)

npm run build \
  > "$OUT/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

if [ "$TSC_ERRORS" -ne 0 ]; then
  echo
  cat "$OUT/tsc-after.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  echo
  tail -100 "$OUT/build.log"
fi


echo
echo "[8/9] RUNTIME + ISOLATION GATE"

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

EMPTY_PLATFORM=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

CANONICAL_CHANGED=$(
  git status --porcelain \
    src/shared/workspaces \
    | wc -l \
    | tr -d ' '
)

LEGACY_CHANGED=$(
  git status --porcelain \
    src/shared/workspace \
    | wc -l \
    | tr -d ' '
)

MAIN_CHANGED=$(
  git status --porcelain \
    src/main.tsx \
    | wc -l \
    | tr -d ' '
)

echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY_PLATFORM"
echo "Canonical changes    : $CANONICAL_CHANGED"
echo "Legacy changes       : $LEGACY_CHANGED"
echo "main.tsx changes     : $MAIN_CHANGED"


echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.42 RESULT"
echo "========================================"

echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Empty Platform files   : $EMPTY_PLATFORM"
echo
echo "Workspace engine id    : $WORKSPACE_ID"
echo "Workspace manifest refs: $WORKSPACE_MANIFEST"
echo "Core dependency refs   : $CORE_DEP"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$WORKSPACE_ID" -eq 1 ] \
  && echo "✓ WORKSPACE ENGINE CREATED" \
  || echo "⚠ WORKSPACE ENGINE ID INVALID"

[ "$WORKSPACE_MANIFEST" -eq 1 ] \
  && echo "✓ WORKSPACE MANIFEST ACTIVE" \
  || echo "⚠ WORKSPACE MANIFEST INVALID"

[ "$CORE_DEP" -eq 1 ] \
  && echo "✓ WORKSPACE DEPENDS ON CORE" \
  || echo "⚠ CORE DEPENDENCY INVALID"

[ "$EMPTY_PLATFORM" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ PLATFORM EMPTY FILES"

echo
echo "ACTIVATION PATH:"
echo "CoreEngine"
echo "    ↓"
echo "WorkspaceEngine"
echo
echo "WorkspaceEngine currently owns"
echo "lifecycle only."
echo
echo "It DOES NOT consume:"
echo "  src/shared/workspaces"
echo "  src/shared/workspace"

echo
echo "MODIFIED:"
echo "  platform/engines/workspace"
echo "  platform/engines/index.ts"
echo "  defaultManifests.ts"

echo
echo "NOT INTENTIONALLY MODIFIED:"
echo "  src/shared/workspaces"
echo "  src/shared/workspace"
echo "  main.tsx"
echo "  PlatformRuntime"
echo "  PlatformBootstrap"
echo "  EngineLoader"
echo "  EngineManager"
echo "  EngineRegistry"
echo "  CoreEngine"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.43 — WORKSPACE ENGINE RUNTIME PROBE"

echo
echo "Backup:"
echo "$BACKUP"

echo "========================================"
echo " PATCH000.42 SELESAI"
echo "========================================"

if \
  [ "$TSC_ERRORS" -ne 0 ] || \
  [ "$BUILD_EXIT" -ne 0 ] || \
  [ "$WORKSPACE_ID" -ne 1 ] || \
  [ "$WORKSPACE_MANIFEST" -ne 1 ] || \
  [ "$CORE_DEP" -ne 1 ]; then

  exit 1
fi
