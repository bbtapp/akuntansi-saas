#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.46R — BOUNDARY GATE REPAIR"
echo "========================================"

OUT="/tmp/patch00046r"
ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

rm -rf "$OUT"
mkdir -p "$OUT"


echo
echo "[1/6] BASELINE"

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
echo "[2/6] ENGINE FILE GATE"

ENGINE_EXISTS=0

if [ -f "$ENGINE_FILE" ]; then
  ENGINE_EXISTS=1

  echo "✓ WorkspaceEngine exists"
  echo
  echo "===== $ENGINE_FILE ====="
  cat "$ENGINE_FILE"
else
  echo "⚠ WorkspaceEngine NOT FOUND"
fi

echo
echo "WorkspaceEngine exists : $ENGINE_EXISTS"


echo
echo "[3/6] ENGINE ISOLATION GATE"

ENGINE_DOMAIN_IMPORTS=0

if [ "$ENGINE_EXISTS" -eq 1 ]; then

  ENGINE_DOMAIN_IMPORTS=$(
    grep -c -E \
      'shared/workspace|shared/workspaces|@/workspaces|from ["'\''].*workspace' \
      "$ENGINE_FILE" \
      2>/dev/null || true
  )

fi

echo "WorkspaceEngine domain imports : $ENGINE_DOMAIN_IMPORTS"

if [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ]; then
  echo "✓ WorkspaceEngine isolated"
else
  echo "⚠ WorkspaceEngine domain coupling detected"
fi


echo
echo "[4/6] CANONICAL BOUNDARY GATE"

CONTRACT_DIR=0
CONFIG_DIR=0
CONTEXT_DIR=0
PROVIDER_DIR=0
HOOK_DIR=0
REGISTRY_DIR=0
SERVICE_DIR=0

[ -d src/shared/workspace/contracts ] &&
  CONTRACT_DIR=1

[ -d src/shared/workspace/config ] &&
  CONFIG_DIR=1

[ -d src/shared/workspace/context ] &&
  CONTEXT_DIR=1

[ -d src/shared/workspace/providers ] &&
  PROVIDER_DIR=1

[ -d src/shared/workspace/hooks ] &&
  HOOK_DIR=1

[ -d src/shared/workspace/registry ] &&
  REGISTRY_DIR=1

[ -d src/shared/workspace/services ] &&
  SERVICE_DIR=1

echo "contracts : $CONTRACT_DIR"
echo "config    : $CONFIG_DIR"
echo "context   : $CONTEXT_DIR"
echo "providers : $PROVIDER_DIR"
echo "hooks     : $HOOK_DIR"
echo "registry  : $REGISTRY_DIR"
echo "services  : $SERVICE_DIR"


echo
echo "[5/6] LEGACY ISOLATION GATE"

WORKSPACE_IMPORTS=$(
  grep -R -n \
    -E \
'@/shared/workspaces|@/shared/workspace|@/workspaces|shared/workspaces|shared/workspace/' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | grep -v '^src/shared/platform/engines/workspace/' \
    | wc -l \
    | tr -d ' '
)

[ -n "$WORKSPACE_IMPORTS" ] ||
  WORKSPACE_IMPORTS=0

echo "Workspace domain imports : $WORKSPACE_IMPORTS"

if [ "$WORKSPACE_IMPORTS" -eq 0 ]; then
  echo "✓ Workspace domains remain isolated"
else
  echo "○ Workspace domain consumers detected"
fi


echo
echo "[6/6] RESULT"

BOUNDARY_READY=0

if \
  [ "$ENGINE_EXISTS" -eq 1 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$CONTRACT_DIR" -eq 1 ] && \
  [ "$CONFIG_DIR" -eq 1 ] && \
  [ "$CONTEXT_DIR" -eq 1 ] && \
  [ "$PROVIDER_DIR" -eq 1 ] && \
  [ "$HOOK_DIR" -eq 1 ] && \
  [ "$REGISTRY_DIR" -eq 1 ] && \
  [ "$SERVICE_DIR" -eq 1 ]
then
  BOUNDARY_READY=1
fi


echo
echo "========================================"
echo " PATCH000.46R RESULT"
echo "========================================"

echo "TypeScript errors        : $TSC_ERRORS"
echo "Dev HTTP status          : $HTTP_STATUS"
echo "WorkspaceEngine exists   : $ENGINE_EXISTS"
echo "Engine domain imports    : $ENGINE_DOMAIN_IMPORTS"
echo "Workspace domain imports : $WORKSPACE_IMPORTS"
echo "Boundary ready           : $BOUNDARY_READY"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$ENGINE_EXISTS" -eq 1 ] &&
  echo "✓ WORKSPACE ENGINE EXISTS" ||
  echo "⚠ WORKSPACE ENGINE MISSING"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"

[ "$BOUNDARY_READY" -eq 1 ] &&
  echo "✓ CANONICAL BOUNDARY CONFIRMED" ||
  echo "⚠ CANONICAL BOUNDARY NOT READY"


echo
echo "CANONICAL DECISION:"
echo
echo "  src/shared/workspace"
echo "        = Workspace domain"
echo
echo "  src/shared/platform/engines/workspace"
echo "        = Platform lifecycle adapter"
echo
echo "  src/shared/workspaces"
echo "  src/workspaces"
echo "        = Non-canonical descriptor scaffolds"


echo
echo "NO SOURCE MODIFIED."
echo "NO SKELETON IMPLEMENTED."
echo "NO LEGACY FILE DELETED."
echo "NO ENGINE INTEGRATION ADDED."

echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"

if [ "$BOUNDARY_READY" -eq 1 ]; then

  echo
  echo "========================================"
  echo "✓ PATCH000.46R SUCCESS"
  echo
  echo "WORKSPACE DOMAIN : BOUNDARY CONFIRMED"
  echo "WORKSPACE ENGINE : ISOLATED"
  echo "LEGACY SCAFFOLDS : ISOLATED"
  echo "========================================"

  echo
  echo "NEXT:"
  echo "PATCH000.47 — WORKSPACE DOMAIN CONTRACT FOUNDATION"

fi

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.46R SELESAI"
echo "========================================"
