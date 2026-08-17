#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.46 — WORKSPACE CANONICAL BOUNDARY DECISION"
echo "========================================"

OUT="/tmp/patch00046"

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
echo "[2/8] CANONICAL DOMAIN STRUCTURE"

find src/shared/workspace \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -print \
  | sort \
  | tee "$OUT/canonical-files.log"

CANONICAL_TOTAL=$(
  wc -l < "$OUT/canonical-files.log" |
    tr -d ' '
)

CANONICAL_EMPTY=$(
  find src/shared/workspace \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo
echo "Canonical files : $CANONICAL_TOTAL"
echo "Canonical empty : $CANONICAL_EMPTY"


echo
echo "[3/8] CANONICAL DOMAIN INTENT"

for domain in \
  contracts \
  config \
  context \
  providers \
  hooks \
  registry \
  services
do
  if [ -d "src/shared/workspace/$domain" ]; then
    echo "✓ $domain"
  else
    echo "⚠ missing: $domain"
  fi
done

echo
echo "===== root barrel ====="

cat src/shared/workspace/index.ts


echo
echo "[4/8] LEGACY DESCRIPTOR SETS"

SHARED_DESCRIPTOR_FILES=$(
  find src/shared/workspaces \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

ROOT_DESCRIPTOR_FILES=$(
  find src/workspaces \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

echo "src/shared/workspaces files : $SHARED_DESCRIPTOR_FILES"
echo "src/workspaces files        : $ROOT_DESCRIPTOR_FILES"

echo
echo "Descriptor IDs:"

grep -R \
  -E 'id:[[:space:]]*"[^"]+"' \
  src/shared/workspaces \
  src/workspaces \
  --include='workspace.ts' \
  2>/dev/null \
  | sort \
  | tee "$OUT/descriptor-ids.log" || true


echo
echo "[5/8] DEPENDENCY SAFETY AUDIT"

grep -R -n \
  -E \
'@/shared/workspaces|@/shared/workspace|@/workspaces|shared/workspaces|shared/workspace/' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/workspace-imports.log" || true

IMPORT_COUNT=$(
  wc -l < "$OUT/workspace-imports.log" |
    tr -d ' '
)

echo
echo "Workspace domain imports : $IMPORT_COUNT"


echo
echo "[6/8] PLATFORM OWNERSHIP AUDIT"

grep -R -n \
  -E \
'WorkspaceEngine|WorkspaceRegistry|WorkspaceService|registerWorkspace' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/platform-workspace.log" || true

ENGINE_FILE=
"src/shared/platform/engines/workspace/WorkspaceEngine.ts"

ENGINE_EXISTS=0

if [ -f "$ENGINE_FILE" ]; then
  ENGINE_EXISTS=1
fi

ENGINE_DOMAIN_IMPORTS=$(
  grep -c \
    -E \
'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE_FILE" \
    2>/dev/null || true
)

echo
echo "WorkspaceEngine exists         : $ENGINE_EXISTS"
echo "WorkspaceEngine domain imports : $ENGINE_DOMAIN_IMPORTS"


echo
echo "[7/8] BOUNDARY INVARIANTS"

CONTRACT_DIR=0
REGISTRY_DIR=0
SERVICE_DIR=0
PROVIDER_DIR=0
CONTEXT_DIR=0

[ -d src/shared/workspace/contracts ] &&
  CONTRACT_DIR=1

[ -d src/shared/workspace/registry ] &&
  REGISTRY_DIR=1

[ -d src/shared/workspace/services ] &&
  SERVICE_DIR=1

[ -d src/shared/workspace/providers ] &&
  PROVIDER_DIR=1

[ -d src/shared/workspace/context ] &&
  CONTEXT_DIR=1

echo "contracts boundary : $CONTRACT_DIR"
echo "registry boundary  : $REGISTRY_DIR"
echo "services boundary  : $SERVICE_DIR"
echo "providers boundary : $PROVIDER_DIR"
echo "context boundary   : $CONTEXT_DIR"

echo
echo "Canonical architecture:"
echo
echo "Platform"
echo "└── WorkspaceEngine"
echo "      ↓"
echo "    Workspace Domain"
echo "    src/shared/workspace"
echo "      ├── contracts"
echo "      ├── config"
echo "      ├── registry"
echo "      ├── services"
echo "      ├── context"
echo "      ├── providers"
echo "      └── hooks"
echo
echo "Legacy descriptor sets remain isolated:"
echo "  src/shared/workspaces"
echo "  src/workspaces"


echo
echo "[8/8] RESULT"

BOUNDARY_READY=0

if \
  [ "$CONTRACT_DIR" -eq 1 ] && \
  [ "$REGISTRY_DIR" -eq 1 ] && \
  [ "$SERVICE_DIR" -eq 1 ] && \
  [ "$PROVIDER_DIR" -eq 1 ] && \
  [ "$CONTEXT_DIR" -eq 1 ] && \
  [ "$ENGINE_EXISTS" -eq 1 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ]
then
  BOUNDARY_READY=1
fi

echo
echo "========================================"
echo " PATCH000.46 RESULT"
echo "========================================"

echo "TypeScript errors        : $TSC_ERRORS"
echo "Dev HTTP status          : $HTTP_STATUS"
echo
echo "Canonical files          : $CANONICAL_TOTAL"
echo "Canonical empty          : $CANONICAL_EMPTY"
echo
echo "Shared descriptor files  : $SHARED_DESCRIPTOR_FILES"
echo "Root descriptor files    : $ROOT_DESCRIPTOR_FILES"
echo
echo "Workspace imports        : $IMPORT_COUNT"
echo "Engine domain imports    : $ENGINE_DOMAIN_IMPORTS"
echo "Boundary ready           : $BOUNDARY_READY"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$BOUNDARY_READY" -eq 1 ] &&
  echo "✓ CANONICAL BOUNDARY CONFIRMED" ||
  echo "⚠ CANONICAL BOUNDARY NOT READY"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE ALREADY COUPLED"

echo
echo "DECISION:"
echo "  CANONICAL DOMAIN"
echo "    src/shared/workspace"
echo
echo "  PLATFORM ADAPTER"
echo "    src/shared/platform/engines/workspace"
echo
echo "  NON-CANONICAL DESCRIPTOR SCAFFOLDS"
echo "    src/shared/workspaces"
echo "    src/workspaces"
echo
echo "IMPORTANT:"
echo "  No legacy files deleted."
echo "  No skeleton implemented."
echo "  No descriptor migrated."
echo "  No Engine integration added."
echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.47 — WORKSPACE DOMAIN CONTRACT FOUNDATION"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.46 SELESAI"
echo "========================================"
