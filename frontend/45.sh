#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.45 — WORKSPACE DOMAIN BOUNDARY AUDIT"
echo "========================================"

OUT="/tmp/patch00045"
rm -rf "$OUT"
mkdir -p "$OUT"


echo
echo "[1/9] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/tsc.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"


echo
echo "[2/9] SHARED WORKSPACES — FULL SOURCE"

find src/shared/workspaces \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -print \
  | sort \
  | while read -r file; do
      echo
      echo "===== $file ====="
      cat "$file"
    done \
  | tee "$OUT/shared-workspaces.log"


echo
echo "[3/9] ROOT WORKSPACES — FULL SOURCE"

if [ -d src/workspaces ]; then

  find src/workspaces \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -print \
    | sort \
    | while read -r file; do
        echo
        echo "===== $file ====="
        cat "$file"
      done \
    | tee "$OUT/root-workspaces.log"

else
  echo "src/workspaces NOT FOUND"
  : > "$OUT/root-workspaces.log"
fi


echo
echo "[4/9] LEGACY WORKSPACE SKELETON MAP"

if [ -d src/shared/workspace ]; then

  find src/shared/workspace \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -print \
    | sort \
    | while read -r file; do

        SIZE=$(wc -c < "$file" | tr -d ' ')

        printf '%-80s %s bytes\n' \
          "$file" "$SIZE"

      done \
    | tee "$OUT/legacy-map.log"

else
  echo "src/shared/workspace NOT FOUND"
  : > "$OUT/legacy-map.log"
fi


echo
echo "[5/9] WORKSPACE CONTRACT SEARCH"

grep -R -n \
  -E \
'Workspace(Context|Provider|Registry|Service|Manifest|Descriptor|Definition|Config|State)|interface .*Workspace|type .*Workspace|class .*Workspace' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/contracts.log" || true


echo
echo "[6/9] REGISTRATION SEMANTICS"

grep -R -n \
  -E \
'registerWorkspace|unregisterWorkspace|workspaceRegistry|WorkspaceRegistry|workspaceService|WorkspaceService' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/registration.log" || true

echo
echo "===== REGISTER FUNCTION BODIES ====="

find src \
  -type f \
  -name 'register.ts' \
  -path '*Workspace*' \
  -print \
  | sort \
  | while read -r file; do
      echo
      echo "===== $file ====="
      cat "$file"
    done \
  | tee "$OUT/register-bodies.log"


echo
echo "[7/9] IMPORT GRAPH"

echo "===== imports from @/shared/workspaces ====="

grep -R -n \
  -E \
'from ["'\'']@/shared/workspaces|from ["'\''][^"'\'']*shared/workspaces' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/import-shared-workspaces.log" || true

echo
echo "===== imports from @/shared/workspace ====="

grep -R -n \
  -E \
'from ["'\'']@/shared/workspace|from ["'\''][^"'\'']*shared/workspace/' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/import-shared-workspace.log" || true

echo
echo "===== imports from @/workspaces ====="

grep -R -n \
  -E \
'from ["'\'']@/workspaces|from ["'\''][^"'\'']*workspaces/' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/import-root-workspaces.log" || true


echo
echo "[8/9] UI VS DOMAIN CLASSIFICATION SIGNALS"

SHARED_MODULES=$(
  grep -R \
    -E 'modules:[[:space:]]*\[\]' \
    src/shared/workspaces \
    --include='workspace.ts' \
    2>/dev/null \
    | wc -l \
    | tr -d ' '
)

SHARED_ENABLED=$(
  grep -R \
    -E 'enabled:[[:space:]]*true' \
    src/shared/workspaces \
    --include='workspace.ts' \
    2>/dev/null \
    | wc -l \
    | tr -d ' '
)

REGISTER_COUNT=$(
  grep -R \
    -E 'export function registerWorkspace' \
    src/shared/workspaces \
    --include='register.ts' \
    2>/dev/null \
    | wc -l \
    | tr -d ' '
)

LEGACY_EMPTY=$(
  find src/shared/workspace \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    2>/dev/null \
    | wc -l \
    | tr -d ' '
)

ROOT_WORKSPACE_FILES=$(
  find src/workspaces \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    2>/dev/null \
    | wc -l \
    | tr -d ' '
)

echo "shared descriptors modules=[] : $SHARED_MODULES"
echo "shared descriptors enabled    : $SHARED_ENABLED"
echo "shared register functions      : $REGISTER_COUNT"
echo "legacy empty files             : $LEGACY_EMPTY"
echo "root workspace files           : $ROOT_WORKSPACE_FILES"


echo
echo "[9/9] RESULT"

SHARED_IMPORTS=$(
  wc -l < "$OUT/import-shared-workspaces.log" \
  | tr -d ' '
)

LEGACY_IMPORTS=$(
  wc -l < "$OUT/import-shared-workspace.log" \
  | tr -d ' '
)

ROOT_IMPORTS=$(
  wc -l < "$OUT/import-root-workspaces.log" \
  | tr -d ' '
)

echo
echo "========================================"
echo " PATCH000.45 RESULT"
echo "========================================"

echo "TypeScript errors       : $TSC_ERRORS"
echo "Dev HTTP status         : $HTTP_STATUS"
echo
echo "Shared modules=[]       : $SHARED_MODULES"
echo "Shared enabled=true     : $SHARED_ENABLED"
echo "Shared registrations    : $REGISTER_COUNT"
echo
echo "Shared workspace imports: $SHARED_IMPORTS"
echo "Legacy workspace imports: $LEGACY_IMPORTS"
echo "Root workspace imports  : $ROOT_IMPORTS"
echo
echo "Legacy empty files      : $LEGACY_EMPTY"
echo "Root workspace files    : $ROOT_WORKSPACE_FILES"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$SHARED_MODULES" -eq 6 ] \
  && echo "✓ SIX SHARED DESCRIPTORS DETECTED" \
  || echo "○ SHARED DESCRIPTOR COUNT = $SHARED_MODULES"

[ "$REGISTER_COUNT" -eq 6 ] \
  && echo "✓ SIX REGISTRATION ENTRYPOINTS DETECTED" \
  || echo "○ REGISTRATION COUNT = $REGISTER_COUNT"

echo
echo "BOUNDARY DECISION DEFERRED."
echo
echo "This patch does NOT assume that:"
echo "  shared/workspaces = domain workspace registry"
echo "  shared/workspace  = canonical domain"
echo "  src/workspaces    = canonical domain"
echo
echo "We first inspect:"
echo "  descriptor shape"
echo "  registration bodies"
echo "  contracts"
echo "  imports"
echo "  ownership"
echo "  runtime consumers"
echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"
echo
echo "NEXT AFTER REVIEW:"
echo "PATCH000.46 — WORKSPACE CANONICAL BOUNDARY DECISION"
echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.45 SELESAI"
echo "========================================"
