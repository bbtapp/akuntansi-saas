#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.59 — WORKSPACE ENGINE SHARED RUNTIME INTEGRATION READINESS"
echo "========================================"

OUT="/tmp/patch00059"

ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
MANIFESTS="src/shared/platform/bootstrap/defaultManifests.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
CONFIG="src/shared/workspace/config/workspaces.ts"
MAIN="src/main.tsx"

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
echo "[2/8] WORKSPACE ENGINE BASELINE"

cat "$ENGINE"

ENGINE_OWNER_REFS=$(
  grep -c -E \
    'WorkspaceRuntimeOwner|workspaceRuntimeOwner' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_RUNTIME_REFS=$(
  grep -c -E \
    'WorkspaceRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_DOMAIN_IMPORTS=$(
  grep -c -E \
    'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE" \
    2>/dev/null || true
)

echo
echo "Engine owner refs     : $ENGINE_OWNER_REFS"
echo "Engine runtime refs   : $ENGINE_RUNTIME_REFS"
echo "Engine domain imports : $ENGINE_DOMAIN_IMPORTS"

echo
echo "[3/8] SHARED OWNER CONTRACT"

cat "$OWNER"

OWNER_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$OWNER" || true
)

OWNER_SINGLETON_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntimeOwner[[:space:]]*\(' \
    "$OWNER" || true
)

OWNER_GET_RUNTIME=$(
  grep -c -E \
    'getRuntime[[:space:]]*\(' \
    "$OWNER" || true
)

OWNER_PEEK=$(
  grep -c -E \
    'peek[[:space:]]*\(' \
    "$OWNER" || true
)

OWNER_RESET=$(
  grep -c -E \
    'reset[[:space:]]*\(' \
    "$OWNER" || true
)

echo
echo "Owner runtime creation   : $OWNER_RUNTIME_CREATION"
echo "Owner singleton creation : $OWNER_SINGLETON_CREATION"
echo "Owner getRuntime         : $OWNER_GET_RUNTIME"
echo "Owner peek               : $OWNER_PEEK"
echo "Owner reset              : $OWNER_RESET"

echo
echo "[4/8] PROVIDER OWNERSHIP CONTRACT"

PROVIDER_OWNER_REFS=$(
  grep -c \
    'workspaceRuntimeOwner' \
    "$PROVIDER" || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" || true
)

PROVIDER_DIRECT_RUNTIME=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$PROVIDER" || true
)

PROVIDER_REGISTRY_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRegistry[[:space:]]*\(' \
    "$PROVIDER" || true
)

PROVIDER_SERVICE_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceService[[:space:]]*\(' \
    "$PROVIDER" || true
)

echo "Provider owner refs       : $PROVIDER_OWNER_REFS"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime   : $PROVIDER_DIRECT_RUNTIME"
echo "Provider registry creation: $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation : $PROVIDER_SERVICE_CREATION"

echo
echo "[5/8] ACTIVATION + CONFIG CONTRACT"

echo
echo "===== Workspace manifest ====="

grep -n -A12 -B3 \
  'id: "workspace"' \
  "$MANIFESTS" || true

WORKSPACE_MANIFESTS=$(
  grep -c \
    'id: "workspace"' \
    "$MANIFESTS" || true
)

CORE_DEPENDENCY=$(
  grep -c \
    '"core"' \
    "$MANIFESTS" || true
)

echo
echo "===== Default workspace config ====="

cat "$CONFIG"

DEFAULT_WORKSPACE_ID=$(
  grep -c \
    'id: "default"' \
    "$CONFIG" || true
)

echo
echo "Workspace manifests  : $WORKSPACE_MANIFESTS"
echo "Core dependency refs : $CORE_DEPENDENCY"
echo "Default workspace id : $DEFAULT_WORKSPACE_ID"

echo
echo "[6/8] CONSTRUCTION PATH AUDIT"

RUNTIME_CREATIONS_TOTAL=$(
  grep -R -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l |
  tr -d ' '
)

REGISTRY_CREATIONS_TOTAL=$(
  grep -R -E \
    '^[[:space:]]*new WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l |
  tr -d ' '
)

SERVICE_CREATIONS_TOTAL=$(
  grep -R -E \
    '^[[:space:]]*new WorkspaceService[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l |
  tr -d ' '
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    "$MAIN" \
    2>/dev/null || true
)

echo "Runtime creations total  : $RUNTIME_CREATIONS_TOTAL"
echo "Registry creations total : $REGISTRY_CREATIONS_TOTAL"
echo "Service creations total  : $SERVICE_CREATIONS_TOTAL"
echo "main.tsx workspace refs  : $MAIN_WORKSPACE_REFS"

echo
echo "[7/8] INTEGRATION DECISION"

READINESS=1

if \
  [ "$TSC_ERRORS" -ne 0 ] || \
  [ "$HTTP_STATUS" != "200" ] || \
  [ "$ENGINE_OWNER_REFS" -ne 0 ] || \
  [ "$ENGINE_RUNTIME_REFS" -ne 0 ] || \
  [ "$ENGINE_DOMAIN_IMPORTS" -ne 0 ] || \
  [ "$OWNER_RUNTIME_CREATION" -ne 1 ] || \
  [ "$OWNER_SINGLETON_CREATION" -ne 1 ] || \
  [ "$OWNER_GET_RUNTIME" -ne 1 ] || \
  [ "$OWNER_PEEK" -ne 1 ] || \
  [ "$OWNER_RESET" -ne 1 ] || \
  [ "$PROVIDER_GET_RUNTIME" -ne 1 ] || \
  [ "$PROVIDER_DIRECT_RUNTIME" -ne 0 ] || \
  [ "$PROVIDER_REGISTRY_CREATION" -ne 0 ] || \
  [ "$PROVIDER_SERVICE_CREATION" -ne 0 ] || \
  [ "$WORKSPACE_MANIFESTS" -ne 1 ] || \
  [ "$DEFAULT_WORKSPACE_ID" -ne 1 ] || \
  [ "$RUNTIME_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$REGISTRY_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$SERVICE_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$MAIN_WORKSPACE_REFS" -ne 0 ]
then
  READINESS=0
fi

echo "Integration ready : $READINESS"

echo
echo "Proposed ownership:"
echo
echo "  Platform"
echo "     │"
echo "     └── WorkspaceEngine"
echo "             │"
echo "             ▼"
echo "      workspaceRuntimeOwner"
echo "             │"
echo "             ▼"
echo "       WorkspaceRuntime"
echo "          /        \\"
echo "         /          \\"
echo "   Registry        Service"
echo "       ▲"
echo "       │"
echo " WorkspaceProvider"
echo "       │"
echo "       └── same owner/runtime"
echo
echo "Invariant:"
echo "  Engine and Provider MUST resolve"
echo "  the same WorkspaceRuntime instance."

echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.59 RESULT"
echo "========================================"

echo "TypeScript errors          : $TSC_ERRORS"
echo "Dev HTTP status            : $HTTP_STATUS"
echo
echo "Engine owner refs          : $ENGINE_OWNER_REFS"
echo "Engine runtime refs        : $ENGINE_RUNTIME_REFS"
echo "Engine domain imports      : $ENGINE_DOMAIN_IMPORTS"
echo
echo "Owner runtime creation     : $OWNER_RUNTIME_CREATION"
echo "Owner singleton creation   : $OWNER_SINGLETON_CREATION"
echo "Owner getRuntime           : $OWNER_GET_RUNTIME"
echo "Owner peek                 : $OWNER_PEEK"
echo "Owner reset                : $OWNER_RESET"
echo
echo "Provider owner refs        : $PROVIDER_OWNER_REFS"
echo "Provider getRuntime refs   : $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime    : $PROVIDER_DIRECT_RUNTIME"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"
echo
echo "Workspace manifests        : $WORKSPACE_MANIFESTS"
echo "Core dependency refs       : $CORE_DEPENDENCY"
echo "Default workspace id       : $DEFAULT_WORKSPACE_ID"
echo
echo "Runtime creations total    : $RUNTIME_CREATIONS_TOTAL"
echo "Registry creations total   : $REGISTRY_CREATIONS_TOTAL"
echo "Service creations total    : $SERVICE_CREATIONS_TOTAL"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"
echo "Integration ready          : $READINESS"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$PROVIDER_GET_RUNTIME" -eq 1 ] &&
  [ "$PROVIDER_DIRECT_RUNTIME" -eq 0 ] &&
  echo "✓ PROVIDER USES SHARED OWNER" ||
  echo "⚠ PROVIDER OWNERSHIP INVALID"

[ "$OWNER_RUNTIME_CREATION" -eq 1 ] &&
  [ "$OWNER_SINGLETON_CREATION" -eq 1 ] &&
  echo "✓ SHARED OWNER CONTRACT INTACT" ||
  echo "⚠ SHARED OWNER CONTRACT INVALID"

[ "$ENGINE_OWNER_REFS" -eq 0 ] &&
  [ "$ENGINE_RUNTIME_REFS" -eq 0 ] &&
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL LIFECYCLE ONLY" ||
  echo "⚠ WORKSPACE ENGINE ALREADY COUPLED"

[ "$RUNTIME_CREATIONS_TOTAL" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" ||
  echo "⚠ MULTIPLE RUNTIME CONSTRUCTION PATHS"

[ "$REGISTRY_CREATIONS_TOTAL" -eq 1 ] &&
  [ "$SERVICE_CREATIONS_TOTAL" -eq 1 ] &&
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH" ||
  echo "⚠ DOMAIN CONSTRUCTION PATH INVALID"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT WORKSPACE INTEGRATION DETECTED"

if [ "$READINESS" -eq 1 ]; then
  echo
  echo "========================================"
  echo "✓ PATCH000.59 SUCCESS"
  echo
  echo "WORKSPACE DOMAIN   : READY"
  echo "WORKSPACE RUNTIME  : SHARED"
  echo "PROVIDER OWNERSHIP : SHARED"
  echo "WORKSPACE ENGINE   : READY FOR ADAPTER"
  echo "ROOT INTEGRATION   : NOT STARTED"
  echo "========================================"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.59 READINESS FAILED"
  echo "========================================"
  exit 1
fi

echo
echo "DECISION:"
echo
echo "  WorkspaceEngine must NOT create"
echo "  a second WorkspaceRuntime."
echo
echo "  It should consume the canonical"
echo "  workspaceRuntimeOwner and resolve"
echo "  the same runtime used by Provider."

echo
echo "NO SOURCE MODIFIED."
echo "NO ENGINE INTEGRATION ADDED."
echo "NO ROOT INTEGRATION ADDED."

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.60 — WORKSPACE ENGINE SHARED RUNTIME ADAPTER"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.59 SELESAI"
echo "========================================"
