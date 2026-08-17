#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.41 — WORKSPACE ENGINE ACTIVATION READINESS"
echo "========================================"

OUT="/tmp/patch00041"
rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/8] BASELINE"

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
echo "[2/8] CANONICAL WORKSPACES TREE"

find src/shared/workspaces \
  -type f \
  -print \
  2>/dev/null \
  | sort

echo
echo "===== file contents ====="

while IFS= read -r file; do
  echo
  echo "===== $file ====="
  sed -n '1,240p' "$file"
done < <(
  find src/shared/workspaces \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    | sort
)


echo
echo "[3/8] LEGACY SINGULAR WORKSPACE"

find src/shared/workspace \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -print \
  2>/dev/null \
  | sort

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

echo
echo "Legacy total : $LEGACY_TOTAL"
echo "Legacy empty : $LEGACY_EMPTY"


echo
echo "[4/8] WORKSPACE CONTRACT DISCOVERY"

grep -R -n \
  -E \
'Workspace|workspace|Provider|Registry|Service|Context|initialize|dispose|register|unregister|active|current|select|switch' \
  src/shared/workspaces \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/contracts.log" || true


echo
echo "[5/8] WORKSPACE CONSUMERS"

grep -R -n \
  -E \
'@/shared/workspaces|@/shared/workspace|shared/workspaces|shared/workspace' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/consumers.log" || true

CANONICAL_IMPORTS=$(
  grep -R \
    -E '@/shared/workspaces|shared/workspaces' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l \
    | tr -d ' '
)

LEGACY_IMPORTS=$(
  grep -R \
    -E '@/shared/workspace("|/)|shared/workspace("|/)' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l \
    | tr -d ' '
)

echo
echo "Canonical imports : $CANONICAL_IMPORTS"
echo "Legacy imports    : $LEGACY_IMPORTS"


echo
echo "[6/8] PLATFORM ENGINE CONTRACT"

echo
echo "===== Engine contract ====="

find src/shared/platform \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -exec grep -l \
    -E 'export interface Engine|interface Engine' \
    {} \; \
  2>/dev/null \
  | while IFS= read -r file; do
      echo
      echo "===== $file ====="
      cat "$file"
    done

echo
echo "===== CoreEngine reference ====="

cat \
  src/shared/platform/engines/core/CoreEngine.ts \
  2>/dev/null || true

echo
echo "===== current manifests ====="

cat \
  src/shared/platform/bootstrap/defaultManifests.ts \
  2>/dev/null || true


echo
echo "[7/8] DEPENDENCY + COLLISION AUDIT"

echo
echo "===== imports inside canonical workspaces ====="

grep -R -n \
  -E '^import | from ' \
  src/shared/workspaces \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null || true

echo
echo "===== workspace-like IDs ====="

grep -R -n \
  -E \
'id[[:space:]]*[:=][[:space:]]*["'\''][^"'\'']*workspace|workspaceProvider|WorkspaceProvider' \
  src/shared \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/ids.log" || true

echo
echo "===== platform workspace references ====="

grep -R -n \
  -E 'workspace|Workspace' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null || true


echo
echo "[8/8] RESULT"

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

CANONICAL_IMPLEMENTED=$(
  expr "$CANONICAL_TOTAL" - "$CANONICAL_EMPTY"
)

CORE_MANIFEST=$(
  grep -c \
    'id: "core"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

WORKSPACE_MANIFEST=$(
  grep -c \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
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
echo " PATCH000.41 RESULT"
echo "========================================"

echo "TypeScript errors       : $TSC_ERRORS"
echo "Dev HTTP status         : $HTTP_STATUS"
echo
echo "Canonical total         : $CANONICAL_TOTAL"
echo "Canonical implemented   : $CANONICAL_IMPLEMENTED"
echo "Canonical empty         : $CANONICAL_EMPTY"
echo
echo "Legacy total            : $LEGACY_TOTAL"
echo "Legacy empty            : $LEGACY_EMPTY"
echo
echo "Canonical imports       : $CANONICAL_IMPORTS"
echo "Legacy imports          : $LEGACY_IMPORTS"
echo
echo "Core manifest refs      : $CORE_MANIFEST"
echo "Workspace manifest refs : $WORKSPACE_MANIFEST"
echo "Empty Platform files    : $EMPTY_PLATFORM"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$CANONICAL_EMPTY" -eq 0 ] \
  && echo "✓ CANONICAL WORKSPACES COMPLETE" \
  || echo "⚠ CANONICAL WORKSPACES HAS EMPTY FILES"

[ "$CORE_MANIFEST" -eq 1 ] \
  && echo "✓ CORE ENGINE INTACT" \
  || echo "⚠ CORE MANIFEST CHANGED"

[ "$WORKSPACE_MANIFEST" -eq 0 ] \
  && echo "✓ WORKSPACE ENGINE NOT YET ACTIVATED" \
  || echo "⚠ WORKSPACE MANIFEST ALREADY EXISTS"

[ "$EMPTY_PLATFORM" -eq 0 ] \
  && echo "✓ PLATFORM FOUNDATION INTACT" \
  || echo "⚠ PLATFORM EMPTY FILES"

echo
echo "READINESS RULE:"
echo "  canonical domain : src/shared/workspaces"
echo "  legacy domain    : src/shared/workspace"
echo
echo "NO ACTIVATION PERFORMED."
echo "NO PRODUCTION SOURCE MODIFIED."

echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"
echo "main.tsx MODIFIED : NO"

echo
echo "NEXT AFTER REVIEW:"
echo "PATCH000.42 — WORKSPACE ENGINE ADAPTER"
echo "only if canonical contract is suitable."

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.41 SELESAI"
echo "========================================"
