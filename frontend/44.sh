#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.44 — WORKSPACE INTEGRATION READINESS"
echo "========================================"

OUT="/tmp/patch00044"
rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(grep -c 'error TS' "$OUT/tsc.log" || true)

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"


echo
echo "[2/8] WORKSPACE ENGINE"

echo "===== WorkspaceEngine ====="
cat src/shared/platform/engines/workspace/WorkspaceEngine.ts

echo
echo "===== Workspace manifest ====="
grep -A14 \
  'id: "workspace"' \
  src/shared/platform/bootstrap/defaultManifests.ts \
  || true


echo
echo "[3/8] CANONICAL WORKSPACES STRUCTURE"

find src/shared/workspaces \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -print \
  | sort

echo
echo "===== EXPORT BARRELS ====="

find src/shared/workspaces \
  -name 'index.ts' \
  -type f \
  -print \
  | sort \
  | while read -r file; do
      echo
      echo "===== $file ====="
      cat "$file"
    done


echo
echo "[4/8] DESCRIPTOR CONTRACTS"

grep -R -n \
  -E \
'interface .*Workspace|type .*Workspace|Descriptor|descriptor|registerWorkspace|id:|name:|modules:|enabled:' \
  src/shared/workspaces \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/descriptors.log" || true


echo
echo "[5/8] REGISTRY + SERVICE OWNERSHIP SEARCH"

grep -R -n \
  -E \
'WorkspaceRegistry|WorkspaceService|registerWorkspace|unregisterWorkspace|getWorkspace|listWorkspaces|workspaceRegistry|workspaceService' \
  src/shared \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/ownership.log" || true


echo
echo "[6/8] RUNTIME CONSUMERS"

grep -R -n \
  -E \
'WorkspaceCard|WorkspaceHeader|WorkspaceProvider|WorkspaceSelector|WorkspaceSidebar|WorkspaceSwitcher|registerWorkspace' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | grep -v '^src/shared/workspaces/' \
  | tee "$OUT/consumers.log" || true

CONSUMERS=$(
  wc -l < "$OUT/consumers.log" \
  | tr -d ' '
)

echo
echo "External consumers : $CONSUMERS"


echo
echo "[7/8] DUPLICATE DOMAIN AUDIT"

CANONICAL_TOTAL=$(
  find src/shared/workspaces \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    | wc -l \
    | tr -d ' '
)

CANONICAL_EMPTY=$(
  find src/shared/workspaces \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

LEGACY_TOTAL=$(
  find src/shared/workspace \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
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

echo "Canonical total : $CANONICAL_TOTAL"
echo "Canonical empty : $CANONICAL_EMPTY"
echo "Legacy total    : $LEGACY_TOTAL"
echo "Legacy empty    : $LEGACY_EMPTY"

echo
echo "===== singular workspace non-empty files ====="

find src/shared/workspace \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  ! -size 0 \
  -print \
  2>/dev/null \
  | while read -r file; do
      echo
      echo "===== $file ====="
      cat "$file"
    done


echo
echo "[8/8] RESULT"

WORKSPACE_MANIFEST=$(
  grep -c \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

CORE_DEP=$(
  grep -A14 \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    | grep -c '"core"' \
    || true
)

EMPTY_PLATFORM=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo
echo "========================================"
echo " PATCH000.44 RESULT"
echo "========================================"

echo "TypeScript errors      : $TSC_ERRORS"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Workspace manifest     : $WORKSPACE_MANIFEST"
echo "Core dependency        : $CORE_DEP"
echo "External consumers     : $CONSUMERS"
echo "Canonical files        : $CANONICAL_TOTAL"
echo "Canonical empty        : $CANONICAL_EMPTY"
echo "Legacy files           : $LEGACY_TOTAL"
echo "Legacy empty           : $LEGACY_EMPTY"
echo "Empty Platform files   : $EMPTY_PLATFORM"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$WORKSPACE_MANIFEST" -eq 1 ] \
  && echo "✓ WORKSPACE ENGINE ACTIVE" \
  || echo "⚠ WORKSPACE MANIFEST INVALID"

[ "$CORE_DEP" -eq 1 ] \
  && echo "✓ CORE DEPENDENCY INTACT" \
  || echo "⚠ CORE DEPENDENCY INVALID"

[ "$CANONICAL_EMPTY" -eq 0 ] \
  && echo "✓ CANONICAL WORKSPACES COMPLETE" \
  || echo "⚠ CANONICAL WORKSPACES INCOMPLETE"

[ "$EMPTY_PLATFORM" -eq 0 ] \
  && echo "✓ PLATFORM FOUNDATION INTACT" \
  || echo "⚠ PLATFORM EMPTY FILES"

echo
echo "READINESS QUESTIONS:"
echo "  1. Are descriptors configuration or runtime state?"
echo "  2. Is there an existing registry owner?"
echo "  3. Is there an existing service owner?"
echo "  4. Are descriptors consumed outside their domain?"
echo "  5. Can WorkspaceEngine integrate without UI ownership?"
echo
echo "NO SOURCE MODIFIED."
echo "NO REGISTRY CREATED."
echo "NO SERVICE CREATED."
echo "NO DESCRIPTOR CONNECTED."
echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"
echo
echo "NEXT AFTER REVIEW:"
echo "PATCH000.45 — WORKSPACE DOMAIN BOUNDARY"
echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.44 SELESAI"
echo "========================================"
