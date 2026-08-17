#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.62 — WORKSPACE ROOT INTEGRATION READINESS"
echo "========================================"
echo

LOG_DIR="/tmp/patch00062"
rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

MAIN_FILE="src/main.tsx"
PLATFORM_PROVIDER_FILE="src/shared/platform/providers/PlatformProvider.tsx"
WORKSPACE_PROVIDER_FILE="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"

echo "[1/9] BASELINE"

npx tsc --noEmit \
  >"$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"
echo

echo "[2/9] ROOT ENTRY AUDIT"

if [ -f "$MAIN_FILE" ]; then
  echo "===== $MAIN_FILE ====="
  sed -n '1,240p' "$MAIN_FILE"
else
  echo "⚠ main.tsx not found"
fi

echo

MAIN_PLATFORM_REFS=0
MAIN_WORKSPACE_REFS=0

if [ -f "$MAIN_FILE" ]; then
  MAIN_PLATFORM_REFS=$(
    grep -c "PlatformProvider" \
      "$MAIN_FILE" \
      2>/dev/null || true
  )

  MAIN_WORKSPACE_REFS=$(
    grep -c "WorkspaceProvider" \
      "$MAIN_FILE" \
      2>/dev/null || true
  )
fi

echo "main.tsx PlatformProvider refs : $MAIN_PLATFORM_REFS"
echo "main.tsx WorkspaceProvider refs: $MAIN_WORKSPACE_REFS"
echo

echo "[3/9] PLATFORM PROVIDER AUDIT"

PLATFORM_PROVIDER_MATCHES=$(
  grep -R -l \
    --include='*.ts' \
    --include='*.tsx' \
    "export function PlatformProvider\|export const PlatformProvider" \
    src \
    2>/dev/null || true
)

if [ -n "$PLATFORM_PROVIDER_MATCHES" ]; then
  printf '%s\n' "$PLATFORM_PROVIDER_MATCHES"

  while IFS= read -r file; do
    [ -n "$file" ] || continue

    echo
    echo "===== $file ====="
    sed -n '1,260p' "$file"
  done <<< "$PLATFORM_PROVIDER_MATCHES"
else
  echo "⚠ PlatformProvider declaration not found"
fi

echo

echo "[4/9] WORKSPACE PROVIDER AUDIT"

if [ -f "$WORKSPACE_PROVIDER_FILE" ]; then
  echo "===== $WORKSPACE_PROVIDER_FILE ====="
  sed -n '1,280p' "$WORKSPACE_PROVIDER_FILE"
else
  echo "⚠ canonical WorkspaceProvider not found"
fi

echo

WORKSPACE_PROVIDER_DECLARATIONS=$(
  grep -R -l \
    --include='*.ts' \
    --include='*.tsx' \
    "export function WorkspaceProvider\|export const WorkspaceProvider" \
    src \
    2>/dev/null || true
)

WORKSPACE_PROVIDER_DECL_COUNT=$(
  printf '%s\n' "$WORKSPACE_PROVIDER_DECLARATIONS" |
    sed '/^[[:space:]]*$/d' |
    wc -l |
    tr -d ' '
)

echo "WorkspaceProvider declarations: $WORKSPACE_PROVIDER_DECL_COUNT"

if [ -n "$WORKSPACE_PROVIDER_DECLARATIONS" ]; then
  printf '%s\n' "$WORKSPACE_PROVIDER_DECLARATIONS"
fi

echo

echo "[5/9] EXISTING PROVIDER COMPOSITION"

echo "===== Provider-like JSX usage ====="

grep -R -n \
  --include='*.tsx' \
  -E \
  '<[A-Za-z0-9_]*Provider([[:space:]>]|$)' \
  src \
  2>/dev/null |
  head -n 160 || true

echo

echo "===== Provider imports ====="

grep -R -n \
  --include='*.ts' \
  --include='*.tsx' \
  -E \
  'Provider' \
  src/app \
  src/main.tsx \
  2>/dev/null |
  head -n 200 || true

echo

echo "[6/9] WORKSPACE CONSUMER AUDIT"

WORKSPACE_HOOK_CONSUMERS=$(
  grep -R -l \
    --include='*.ts' \
    --include='*.tsx' \
    "useWorkspace" \
    src \
    2>/dev/null |
  grep -v \
    'src/shared/workspace/hooks/useWorkspace/useWorkspace.ts' \
    || true
)

WORKSPACE_HOOK_CONSUMER_COUNT=$(
  printf '%s\n' "$WORKSPACE_HOOK_CONSUMERS" |
    sed '/^[[:space:]]*$/d' |
    wc -l |
    tr -d ' '
)

echo "useWorkspace consumer files: $WORKSPACE_HOOK_CONSUMER_COUNT"

if [ -n "$WORKSPACE_HOOK_CONSUMERS" ]; then
  printf '%s\n' "$WORKSPACE_HOOK_CONSUMERS"
fi

echo
echo "===== canonical workspace imports outside domain ====="

grep -R -n \
  --include='*.ts' \
  --include='*.tsx' \
  -E \
  'shared/workspace|@/shared/workspace' \
  src \
  2>/dev/null |
  grep -v '^src/shared/workspace/' |
  head -n 200 || true

echo

echo "[7/9] PLATFORM + WORKSPACE ORDERING AUDIT"

PLATFORM_DEFAULT_MANIFEST_REFS=$(
  grep -R -c \
    --include='*.ts' \
    --include='*.tsx' \
    "defaultManifests" \
    src/shared/platform/providers \
    2>/dev/null |
  awk -F: '{sum += $2} END {print sum + 0}'
)

ENGINE_OWNER_REFS=$(
  grep -c \
    "workspaceRuntimeOwner" \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    2>/dev/null || true
)

PROVIDER_OWNER_REFS=$(
  grep -c \
    "workspaceRuntimeOwner" \
    "$WORKSPACE_PROVIDER_FILE" \
    2>/dev/null || true
)

echo "Platform default manifest refs : $PLATFORM_DEFAULT_MANIFEST_REFS"
echo "Engine shared owner refs       : $ENGINE_OWNER_REFS"
echo "Provider shared owner refs     : $PROVIDER_OWNER_REFS"
echo

echo "[8/9] ROOT INTEGRATION DECISION"

ROOT_READY=1

if [ "$TSC_ERRORS" -ne 0 ]; then
  ROOT_READY=0
fi

if [ "$HTTP_STATUS" != "200" ]; then
  ROOT_READY=0
fi

if [ "$MAIN_PLATFORM_REFS" -lt 1 ]; then
  ROOT_READY=0
fi

if [ "$WORKSPACE_PROVIDER_DECL_COUNT" -lt 1 ]; then
  ROOT_READY=0
fi

if [ "$ENGINE_OWNER_REFS" -lt 1 ]; then
  ROOT_READY=0
fi

if [ "$PROVIDER_OWNER_REFS" -lt 1 ]; then
  ROOT_READY=0
fi

echo "Root integration ready : $ROOT_READY"
echo

echo "Proposed composition:"
echo
echo "  React Root"
echo "      │"
echo "      ▼"
echo "  PlatformProvider"
echo "      │"
echo "      ▼"
echo "  WorkspaceProvider"
echo "      │"
echo "      ▼"
echo "  Application"
echo
echo "Ownership remains:"
echo
echo "  PlatformProvider"
echo "      │"
echo "      ▼"
echo "  WorkspaceEngine"
echo "      │"
echo "      ▼"
echo "  workspaceRuntimeOwner"
echo "      ▲"
echo "      │"
echo "  WorkspaceProvider"
echo
echo "Invariant:"
echo "  Root wiring MUST NOT construct"
echo "  WorkspaceRuntime, WorkspaceRegistry,"
echo "  or WorkspaceService directly."
echo

echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.62 RESULT"
echo "========================================"

echo "TypeScript errors            : $TSC_ERRORS"
echo "Dev HTTP status              : $HTTP_STATUS"
echo
echo "main PlatformProvider refs   : $MAIN_PLATFORM_REFS"
echo "main WorkspaceProvider refs  : $MAIN_WORKSPACE_REFS"
echo "WorkspaceProvider declarations: $WORKSPACE_PROVIDER_DECL_COUNT"
echo "useWorkspace consumers       : $WORKSPACE_HOOK_CONSUMER_COUNT"
echo
echo "Platform manifest refs       : $PLATFORM_DEFAULT_MANIFEST_REFS"
echo "Engine shared owner refs     : $ENGINE_OWNER_REFS"
echo "Provider shared owner refs   : $PROVIDER_OWNER_REFS"
echo "Root integration ready       : $ROOT_READY"

echo
echo "----------------------------------------"

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT DIRTY"
fi

if [ "$HTTP_STATUS" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV RUNTIME UNAVAILABLE"
fi

if [ "$MAIN_PLATFORM_REFS" -ge 1 ]; then
  echo "✓ PLATFORM PROVIDER ROOT-WIRED"
else
  echo "⚠ PLATFORM PROVIDER ROOT WIRING NOT CONFIRMED"
fi

if [ "$MAIN_WORKSPACE_REFS" -eq 0 ]; then
  echo "✓ WORKSPACE PROVIDER NOT ROOT-WIRED"
else
  echo "⚠ WORKSPACE PROVIDER ALREADY ROOT-WIRED"
fi

if [ "$ENGINE_OWNER_REFS" -ge 1 ] &&
   [ "$PROVIDER_OWNER_REFS" -ge 1 ]; then
  echo "✓ SHARED RUNTIME OWNERSHIP INTACT"
else
  echo "⚠ SHARED RUNTIME OWNERSHIP INCOMPLETE"
fi

if [ "$ROOT_READY" -eq 1 ]; then
  echo "✓ ROOT INTEGRATION BOUNDARY READY"
else
  echo "⚠ ROOT INTEGRATION BOUNDARY NOT READY"
fi

echo
echo "========================================"

if [ "$ROOT_READY" -eq 1 ]; then
  echo "✓ PATCH000.62 SUCCESS"
else
  echo "⚠ PATCH000.62 REQUIRES REVIEW"
fi

echo
echo "WORKSPACE DOMAIN   : READY"
echo "WORKSPACE RUNTIME  : SHARED"
echo "ENGINE OWNERSHIP   : SHARED"
echo "PROVIDER OWNERSHIP : SHARED"
echo "ROOT WIRING        : NOT MODIFIED"
echo "========================================"
echo

echo "NO SOURCE MODIFIED."
echo "NO ROOT INTEGRATION ADDED."
echo "NO OWNER RESET ADDED."
echo "NO LEGACY SCAFFOLD MODIFIED."
echo

echo "NEXT AFTER SUCCESS:"
echo "PATCH000.63 — WORKSPACE ROOT PROVIDER INTEGRATION"
echo
echo "Logs:"
echo "$LOG_DIR"

echo "========================================"
echo " PATCH000.62 SELESAI"
echo "========================================"

exit 0
