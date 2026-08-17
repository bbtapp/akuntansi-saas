#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.53 — WORKSPACE ENGINE INTEGRATION READINESS"
echo "========================================"

OUT="/tmp/patch00053"

ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
PROVIDER_FILE="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
REGISTRY_FILE="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE_FILE="src/shared/workspace/services/WorkspaceService.ts"
CONFIG_FILE="src/shared/workspace/config/workspaces.ts"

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

if [ ! -f "$ENGINE_FILE" ]; then
  echo "ERROR: WorkspaceEngine missing"
  exit 1
fi

cat "$ENGINE_FILE"

ENGINE_DOMAIN_IMPORTS=$(
  grep -c -E \
    'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE_FILE" \
    2>/dev/null || true
)

ENGINE_CONSTRUCTOR_REFS=$(
  grep -c 'constructor' \
    "$ENGINE_FILE" || true
)

ENGINE_INITIALIZE_REFS=$(
  grep -c 'initialize' \
    "$ENGINE_FILE" || true
)

ENGINE_DISPOSE_REFS=$(
  grep -c 'dispose' \
    "$ENGINE_FILE" || true
)

echo
echo "Engine domain imports : $ENGINE_DOMAIN_IMPORTS"
echo "Engine constructors   : $ENGINE_CONSTRUCTOR_REFS"
echo "Initialize refs       : $ENGINE_INITIALIZE_REFS"
echo "Dispose refs          : $ENGINE_DISPOSE_REFS"


echo
echo "[3/8] DOMAIN OWNERSHIP"

echo
echo "===== WorkspaceRegistry ====="
cat "$REGISTRY_FILE"

echo
echo "===== WorkspaceService ====="
cat "$SERVICE_FILE"

echo
echo "===== defaultWorkspaces ====="
cat "$CONFIG_FILE"


echo
echo "[4/8] PROVIDER OWNERSHIP"

cat "$PROVIDER_FILE"

PROVIDER_REGISTRY_CREATION=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$PROVIDER_FILE" || true
)

PROVIDER_SERVICE_CREATION=$(
  grep -c \
    'new WorkspaceService' \
    "$PROVIDER_FILE" || true
)

echo
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"


echo
echo "[5/8] GLOBAL CONSTRUCTION AUDIT"

grep -R -n \
  --include='*.ts' \
  --include='*.tsx' \
  -E \
  'new WorkspaceRegistry|new WorkspaceService' \
  src \
  > "$OUT/construction.log" || true

cat "$OUT/construction.log"

REGISTRY_CREATIONS=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$OUT/construction.log" || true
)

SERVICE_CREATIONS=$(
  grep -c \
    'new WorkspaceService' \
    "$OUT/construction.log" || true
)

echo
echo "Registry creations : $REGISTRY_CREATIONS"
echo "Service creations  : $SERVICE_CREATIONS"


echo
echo "[6/8] RUNTIME CONSUMER AUDIT"

grep -R -n \
  --include='*.ts' \
  --include='*.tsx' \
  -E \
  'useWorkspace|WorkspaceProvider|WorkspaceContext' \
  src \
  > "$OUT/consumers.log" || true

cat "$OUT/consumers.log"

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    src/main.tsx \
    2>/dev/null || true
)

WIDGET_WORKSPACE_REFS=$(
  grep -R -l \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    'useWorkspace|shared/workspace' \
    src/widgets \
    2>/dev/null |
    wc -l
)

echo
echo "main.tsx workspace refs : $MAIN_WORKSPACE_REFS"
echo "Widget domain consumers : $WIDGET_WORKSPACE_REFS"


echo
echo "[7/8] DUPLICATE OWNERSHIP RISK"

DUPLICATE_RISK=0

if \
  [ "$PROVIDER_REGISTRY_CREATION" -gt 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -gt 0 ]
then
  DUPLICATE_RISK=1
fi

echo "Provider owns registry : $PROVIDER_REGISTRY_CREATION"
echo "Engine domain imports  : $ENGINE_DOMAIN_IMPORTS"
echo "Duplicate risk         : $DUPLICATE_RISK"

echo
echo "Current ownership:"
echo
echo "WorkspaceProvider"
echo "      │"
echo "      ├── creates WorkspaceRegistry"
echo "      │"
echo "      └── creates WorkspaceService"
echo
echo "WorkspaceEngine"
echo "      │"
echo "      └── lifecycle only"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.53 RESULT"
echo "========================================"

echo "TypeScript errors          : $TSC_ERRORS"
echo "Dev HTTP status            : $HTTP_STATUS"
echo
echo "Engine domain imports      : $ENGINE_DOMAIN_IMPORTS"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"
echo "Registry creations total   : $REGISTRY_CREATIONS"
echo "Service creations total    : $SERVICE_CREATIONS"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"
echo "Widget domain consumers    : $WIDGET_WORKSPACE_REFS"
echo "Duplicate ownership risk   : $DUPLICATE_RISK"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ ENGINE ALREADY CONSUMES DOMAIN"

[ "$PROVIDER_REGISTRY_CREATION" -eq 1 ] &&
  echo "✓ PROVIDER CURRENTLY OWNS REGISTRY" ||
  echo "⚠ PROVIDER REGISTRY OWNERSHIP UNEXPECTED"

[ "$PROVIDER_SERVICE_CREATION" -eq 1 ] &&
  echo "✓ PROVIDER CURRENTLY OWNS SERVICE" ||
  echo "⚠ PROVIDER SERVICE OWNERSHIP UNEXPECTED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ DOMAIN NOT ROOT-WIRED" ||
  echo "⚠ ROOT INTEGRATION DETECTED"

echo
echo "========================================"
echo " INTEGRATION DECISION REQUIRED"
echo "========================================"
echo
echo "Do NOT connect WorkspaceEngine yet."
echo
echo "Next architecture decision:"
echo
echo "  Who owns WorkspaceRegistry?"
echo "  Who owns WorkspaceService?"
echo
echo "Candidate target:"
echo
echo "  WorkspaceEngine"
echo "        ↓"
echo "  Workspace Runtime"
echo "        ├── WorkspaceRegistry"
echo "        └── WorkspaceService"
echo "                 ↓"
echo "         WorkspaceProvider"
echo "                 ↓"
echo "         WorkspaceContext"
echo
echo "This would give Platform one canonical"
echo "Workspace runtime instead of allowing"
echo "Platform and React to create separate"
echo "registries/services."

echo
echo "NO SOURCE MODIFIED."
echo "NO ENGINE INTEGRATION ADDED."
echo "NO ROOT INTEGRATION ADDED."

echo
echo "NEXT AFTER REVIEW:"
echo "PATCH000.54 — WORKSPACE RUNTIME OWNERSHIP CONTRACT"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.53 SELESAI"
echo "========================================"
