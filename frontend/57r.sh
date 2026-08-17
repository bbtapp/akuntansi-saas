#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.57R — OWNER COUNTER REPAIR"
echo "========================================"

OUT="/tmp/patch00057r"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
MAIN="src/main.tsx"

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
echo "[2/6] DIAGNOSE OLD COUNTER"

OLD_COUNT=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$OWNER" || true
)

echo "Old broad counter : $OLD_COUNT"

echo
echo "Broad matches:"
grep -n \
  'new WorkspaceRuntime' \
  "$OWNER" || true


echo
echo "[3/6] PRECISE CONSTRUCTION COUNTER"

OWNER_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$OWNER" || true
)

OWNER_INSTANCE_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntimeOwner[[:space:]]*\(' \
    "$OWNER" || true
)

echo "WorkspaceRuntime creation      : $OWNER_RUNTIME_CREATION"
echo "WorkspaceRuntimeOwner instance : $OWNER_INSTANCE_CREATION"


echo
echo "[4/6] OWNERSHIP ISOLATION"

PROVIDER_OWNER_IMPORTS=$(
  grep -c -E \
    'WorkspaceRuntimeOwner|workspaceRuntimeOwner' \
    "$PROVIDER" \
    2>/dev/null || true
)

ENGINE_OWNER_IMPORTS=$(
  grep -c -E \
    'WorkspaceRuntimeOwner|workspaceRuntimeOwner' \
    "$ENGINE" \
    2>/dev/null || true
)

PROVIDER_DIRECT_RUNTIME=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$PROVIDER" \
    2>/dev/null || true
)

ENGINE_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_DOMAIN_IMPORTS=$(
  grep -c -E \
    'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE" \
    2>/dev/null || true
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    "$MAIN" \
    2>/dev/null || true
)

echo "Provider owner imports  : $PROVIDER_OWNER_IMPORTS"
echo "Engine owner imports    : $ENGINE_OWNER_IMPORTS"
echo "Provider direct runtime : $PROVIDER_DIRECT_RUNTIME"
echo "Engine runtime creation : $ENGINE_RUNTIME_CREATION"
echo "Engine domain imports   : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs : $MAIN_WORKSPACE_REFS"


echo
echo "[5/6] BUILD GATE"

BUILD_EXIT=0

npm run build \
  > "$OUT/build.log" 2>&1 ||
  BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"


echo
echo "[6/6] RESULT"

echo
echo "========================================"
echo " PATCH000.57R RESULT"
echo "========================================"

echo "Old broad counter              : $OLD_COUNT"
echo "WorkspaceRuntime creation      : $OWNER_RUNTIME_CREATION"
echo "WorkspaceRuntimeOwner instance : $OWNER_INSTANCE_CREATION"
echo "Provider owner imports         : $PROVIDER_OWNER_IMPORTS"
echo "Engine owner imports           : $ENGINE_OWNER_IMPORTS"
echo "Provider direct runtime        : $PROVIDER_DIRECT_RUNTIME"
echo "Engine runtime creation        : $ENGINE_RUNTIME_CREATION"
echo "Engine domain imports          : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs        : $MAIN_WORKSPACE_REFS"
echo "TypeScript errors              : $TSC_ERRORS"
echo "Build exit                     : $BUILD_EXIT"
echo "Dev HTTP status                : $HTTP_STATUS"

echo
echo "----------------------------------------"

[ "$OLD_COUNT" -eq 2 ] &&
  echo "✓ FALSE POSITIVE REPRODUCED" ||
  echo "⚠ OLD COUNTER RESULT: $OLD_COUNT"

[ "$OWNER_RUNTIME_CREATION" -eq 1 ] &&
  echo "✓ EXACTLY ONE RUNTIME CONSTRUCTION" ||
  echo "⚠ RUNTIME CONSTRUCTION COUNT INVALID"

[ "$OWNER_INSTANCE_CREATION" -eq 1 ] &&
  echo "✓ SINGLE SHARED OWNER INSTANCE" ||
  echo "⚠ OWNER INSTANCE COUNT INVALID"

[ "$PROVIDER_OWNER_IMPORTS" -eq 0 ] &&
  echo "✓ PROVIDER MIGRATION NOT STARTED" ||
  echo "⚠ PROVIDER OWNER USAGE DETECTED"

[ "$ENGINE_OWNER_IMPORTS" -eq 0 ] &&
  echo "✓ ENGINE INTEGRATION NOT STARTED" ||
  echo "⚠ ENGINE OWNER USAGE DETECTED"

[ "$PROVIDER_DIRECT_RUNTIME" -eq 1 ] &&
  echo "✓ PROVIDER BASELINE PRESERVED" ||
  echo "⚠ PROVIDER OWNERSHIP CHANGED"

[ "$ENGINE_RUNTIME_CREATION" -eq 0 ] &&
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT WORKSPACE INTEGRATION DETECTED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"


if \
  [ "$OWNER_RUNTIME_CREATION" -eq 1 ] && \
  [ "$OWNER_INSTANCE_CREATION" -eq 1 ] && \
  [ "$PROVIDER_OWNER_IMPORTS" -eq 0 ] && \
  [ "$ENGINE_OWNER_IMPORTS" -eq 0 ] && \
  [ "$PROVIDER_DIRECT_RUNTIME" -eq 1 ] && \
  [ "$ENGINE_RUNTIME_CREATION" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$MAIN_WORKSPACE_REFS" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.57R SUCCESS"
  echo
  echo "WORKSPACE RUNTIME : CANONICAL"
  echo "SHARED OWNER      : VERIFIED"
  echo "PROVIDER          : UNCHANGED"
  echo "WORKSPACE ENGINE  : ISOLATED"
  echo "ROOT INTEGRATION  : NOT STARTED"
  echo "========================================"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.57R GATE FAILED"
  echo "========================================"
  exit 1
fi

echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.58 — WORKSPACE PROVIDER SHARED RUNTIME MIGRATION"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.57R SELESAI"
echo "========================================"
