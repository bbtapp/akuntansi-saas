#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.56 — WORKSPACE ENGINE RUNTIME OWNERSHIP READINESS"
echo "========================================"

OUT="/tmp/patch00056"

ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
MANIFESTS="src/shared/platform/bootstrap/defaultManifests.ts"

rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"


echo
echo "[2/8] WORKSPACE ENGINE"

if [ -f "$ENGINE" ]; then
  cat "$ENGINE"
else
  echo "ERROR: WorkspaceEngine missing"
  exit 1
fi


echo
echo "[3/8] WORKSPACE RUNTIME"

if [ -f "$RUNTIME" ]; then
  cat "$RUNTIME"
else
  echo "ERROR: WorkspaceRuntime missing"
  exit 1
fi


echo
echo "[4/8] PROVIDER OWNERSHIP"

if [ -f "$PROVIDER" ]; then
  cat "$PROVIDER"
else
  echo "ERROR: WorkspaceProvider missing"
  exit 1
fi

PROVIDER_RUNTIME_CREATION=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$PROVIDER" || true
)

PROVIDER_REGISTRY_CREATION=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$PROVIDER" || true
)

PROVIDER_SERVICE_CREATION=$(
  grep -c \
    'new WorkspaceService' \
    "$PROVIDER" || true
)

echo
echo "Provider runtime creation  : $PROVIDER_RUNTIME_CREATION"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"


echo
echo "[5/8] ENGINE ACTIVATION CONTRACT"

if [ -f "$MANIFESTS" ]; then
  grep -n -A12 -B4 \
    'id: "workspace"' \
    "$MANIFESTS" || true
fi

WORKSPACE_MANIFESTS=$(
  grep -c \
    'id: "workspace"' \
    "$MANIFESTS" \
    2>/dev/null || true
)

CORE_DEPENDENCY=$(
  grep -A12 \
    'id: "workspace"' \
    "$MANIFESTS" \
    2>/dev/null |
  grep -c '"core"' || true
)

echo
echo "Workspace manifests : $WORKSPACE_MANIFESTS"
echo "Core dependency     : $CORE_DEPENDENCY"


echo
echo "[6/8] OWNERSHIP + COUPLING AUDIT"

ENGINE_RUNTIME_IMPORTS=$(
  grep -c -E \
    'WorkspaceRuntime|shared/workspace' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_RUNTIME_CREATION=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)

GLOBAL_RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    'new WorkspaceRuntime' \
    src \
    2>/dev/null |
  wc -l
)

GLOBAL_REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    'new WorkspaceRegistry' \
    src/shared/workspace \
    2>/dev/null |
  wc -l
)

GLOBAL_SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    'new WorkspaceService' \
    src/shared/workspace \
    2>/dev/null |
  wc -l
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    src/main.tsx \
    2>/dev/null || true
)

echo "Engine runtime imports     : $ENGINE_RUNTIME_IMPORTS"
echo "Engine runtime creation    : $ENGINE_RUNTIME_CREATION"
echo "Runtime creations total    : $GLOBAL_RUNTIME_CREATIONS"
echo "Registry creations total   : $GLOBAL_REGISTRY_CREATIONS"
echo "Service creations total    : $GLOBAL_SERVICE_CREATIONS"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"


echo
echo "[7/8] ARCHITECTURE READINESS"

BOUNDARY_READY=1

if [ "$TSC_ERRORS" -ne 0 ]; then
  BOUNDARY_READY=0
fi

if [ "$HTTP_STATUS" != "200" ]; then
  BOUNDARY_READY=0
fi

if [ "$PROVIDER_RUNTIME_CREATION" -ne 1 ]; then
  BOUNDARY_READY=0
fi

if [ "$PROVIDER_REGISTRY_CREATION" -ne 0 ]; then
  BOUNDARY_READY=0
fi

if [ "$PROVIDER_SERVICE_CREATION" -ne 0 ]; then
  BOUNDARY_READY=0
fi

if [ "$ENGINE_RUNTIME_CREATION" -ne 0 ]; then
  BOUNDARY_READY=0
fi

if [ "$WORKSPACE_MANIFESTS" -ne 1 ]; then
  BOUNDARY_READY=0
fi

if [ "$CORE_DEPENDENCY" -lt 1 ]; then
  BOUNDARY_READY=0
fi

if [ "$GLOBAL_REGISTRY_CREATIONS" -ne 1 ]; then
  BOUNDARY_READY=0
fi

if [ "$GLOBAL_SERVICE_CREATIONS" -ne 1 ]; then
  BOUNDARY_READY=0
fi

echo "Boundary ready : $BOUNDARY_READY"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.56 RESULT"
echo "========================================"

echo "TypeScript errors          : $TSC_ERRORS"
echo "Dev HTTP status            : $HTTP_STATUS"
echo
echo "Workspace manifests        : $WORKSPACE_MANIFESTS"
echo "Core dependency            : $CORE_DEPENDENCY"
echo
echo "Provider runtime creation  : $PROVIDER_RUNTIME_CREATION"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"
echo
echo "Engine runtime imports     : $ENGINE_RUNTIME_IMPORTS"
echo "Engine runtime creation    : $ENGINE_RUNTIME_CREATION"
echo "Runtime creations total    : $GLOBAL_RUNTIME_CREATIONS"
echo "Registry creations total   : $GLOBAL_REGISTRY_CREATIONS"
echo "Service creations total    : $GLOBAL_SERVICE_CREATIONS"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"
echo "Boundary ready             : $BOUNDARY_READY"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$PROVIDER_RUNTIME_CREATION" -eq 1 ] &&
  echo "✓ PROVIDER USES WORKSPACE RUNTIME" ||
  echo "⚠ PROVIDER RUNTIME OWNERSHIP INVALID"

[ "$PROVIDER_REGISTRY_CREATION" -eq 0 ] &&
  [ "$PROVIDER_SERVICE_CREATION" -eq 0 ] &&
  echo "✓ PROVIDER HAS NO DIRECT DOMAIN CONSTRUCTION" ||
  echo "⚠ PROVIDER DIRECT DOMAIN CONSTRUCTION DETECTED"

[ "$ENGINE_RUNTIME_CREATION" -eq 0 ] &&
  echo "✓ ENGINE DOES NOT OWN RUNTIME YET" ||
  echo "⚠ ENGINE ALREADY OWNS RUNTIME"

[ "$GLOBAL_REGISTRY_CREATIONS" -eq 1 ] &&
  [ "$GLOBAL_SERVICE_CREATIONS" -eq 1 ] &&
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH" ||
  echo "⚠ DOMAIN CONSTRUCTION PATH INVALID"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT WORKSPACE INTEGRATION DETECTED"

echo

if [ "$BOUNDARY_READY" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.56 SUCCESS"
  echo
  echo "WORKSPACE DOMAIN   : READY"
  echo "WORKSPACE RUNTIME  : CANONICAL"
  echo "PROVIDER OWNERSHIP : MIGRATED"
  echo "WORKSPACE ENGINE   : LIFECYCLE ONLY"
  echo "ENGINE OWNERSHIP   : NOT STARTED"
  echo "ROOT INTEGRATION   : NOT STARTED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.56 READINESS FAILED"
  echo "========================================"
fi

echo
echo "OWNERSHIP QUESTION FOR NEXT PATCH:"
echo
echo "  Should WorkspaceEngine create WorkspaceRuntime,"
echo "  or should WorkspaceRuntime be injected/shared?"
echo
echo "  We must avoid:"
echo
echo "    WorkspaceEngine -> WorkspaceRuntime A"
echo "    WorkspaceProvider -> WorkspaceRuntime B"
echo
echo "  because that creates two independent workspace states."

echo
echo "NO SOURCE MODIFIED."
echo "NO ENGINE INTEGRATION ADDED."
echo "NO ROOT INTEGRATION ADDED."

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.57 — WORKSPACE RUNTIME SHARED OWNERSHIP CONTRACT"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.56 SELESAI"
echo "========================================"
