#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.40 — SECOND ENGINE ACTIVATION READINESS"
echo "========================================"

OUT="/tmp/patch00040"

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
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"


echo
echo "[2/8] CURRENT PLATFORM ACTIVATION"

echo
echo "===== defaultManifests.ts ====="

cat \
  src/shared/platform/bootstrap/defaultManifests.ts \
  2>/dev/null || true

echo
echo "===== Platform engines ====="

find src/shared/platform/engines \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -print \
  2>/dev/null \
  | sort

echo
echo "===== Engine implementations ====="

grep -R -n \
  -E 'implements Engine|readonly id[[:space:]]*=' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null || true


echo
echo "[3/8] CANDIDATE DOMAIN INVENTORY"

DOMAINS=(
  theme
  workspace
  workspaces
  permission
  authz
  modules
  commands
  events
  container
  navigation
  layouts
  design
)

for domain in "${DOMAINS[@]}"; do

  DIR="src/shared/$domain"

  if [ ! -d "$DIR" ]; then
    printf "%-12s missing\n" "$domain"
    continue
  fi

  TOTAL=$(
    find "$DIR" \
      -type f \
      \( -name '*.ts' -o -name '*.tsx' \) \
      | wc -l \
      | tr -d ' '
  )

  EMPTY=$(
    find "$DIR" \
      -type f \
      \( -name '*.ts' -o -name '*.tsx' \) \
      -size 0 \
      | wc -l \
      | tr -d ' '
  )

  IMPLEMENTED=$((TOTAL - EMPTY))

  printf \
    "%-12s total=%-4s implemented=%-4s empty=%-4s\n" \
    "$domain" \
    "$TOTAL" \
    "$IMPLEMENTED" \
    "$EMPTY"

done


echo
echo "[4/8] ENGINE-LIKE CONTRACT DISCOVERY"

for domain in "${DOMAINS[@]}"; do

  DIR="src/shared/$domain"

  [ -d "$DIR" ] || continue

  echo
  echo "===== $domain ====="

  grep -R -n \
    -E \
'class .*Engine|interface .*Engine|initialize\(|dispose\(|start\(|stop\(|Provider|Registry|Service' \
    "$DIR" \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | head -80 || true

done


echo
echo "[5/8] ROOT + CROSS-DOMAIN USAGE"

echo
echo "===== main.tsx ====="

grep -n \
  -E \
'PlatformProvider|ThemeProvider|Workspace|Permission|Authorization|Module' \
  src/main.tsx \
  2>/dev/null || true

echo
echo "===== app/shared imports ====="

grep -R -n \
  -E \
'@/shared/(theme|workspace|workspaces|permission|authz|modules|commands|events|container)' \
  src/app \
  src/widgets \
  src/modules \
  src/pages \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | head -160 || true


echo
echo "[6/8] DEPENDENCY READINESS"

for domain in \
  theme \
  workspace \
  workspaces \
  permission \
  authz \
  modules \
  commands \
  events \
  container

do

  DIR="src/shared/$domain"

  [ -d "$DIR" ] || continue

  IMPORTS=$(
    grep -R \
      -E \
'from ["'\'']@/shared/|from ["'\'']\.\./' \
      "$DIR" \
      --include='*.ts' \
      --include='*.tsx' \
      2>/dev/null \
      | wc -l \
      | tr -d ' '
  )

  PROVIDERS=$(
    grep -R \
      -E \
'export (function|class|const) .*Provider|function .*Provider' \
      "$DIR" \
      --include='*.ts' \
      --include='*.tsx' \
      2>/dev/null \
      | wc -l \
      | tr -d ' '
  )

  SERVICES=$(
    find "$DIR" \
      -type f \
      \( -iname '*service.ts' \
         -o -iname '*registry.ts' \
         -o -iname '*provider.tsx' \) \
      ! -size 0 \
      2>/dev/null \
      | wc -l \
      | tr -d ' '
  )

  printf \
    "%-12s imports=%-4s providers=%-3s services=%-3s\n" \
    "$domain" \
    "$IMPORTS" \
    "$PROVIDERS" \
    "$SERVICES"

done


echo
echo "[7/8] PLATFORM SAFETY CONTRACT"

LOADER="src/shared/platform/loaders/EngineLoader.ts"
RUNTIME="src/shared/platform/runtime/PlatformRuntime.ts"
MANIFESTS="src/shared/platform/bootstrap/defaultManifests.ts"

IDENTITY_GUARD=$(
  grep -c \
    'Engine manifest identity mismatch' \
    "$LOADER" || true
)

PREFLIGHT_GUARD=$(
  grep -c \
    'this.registry.has' \
    "$LOADER" || true
)

ROLLBACK_GUARD=$(
  grep -c \
    'this.registry.unregister' \
    "$LOADER" || true
)

LIFECYCLE_QUEUE=$(
  grep -c \
    'private lifecycle:' \
    "$RUNTIME" || true
)

CORE_MANIFEST=$(
  grep -c \
    'id: "core"' \
    "$MANIFESTS" || true
)

echo "Identity guard  : $IDENTITY_GUARD"
echo "Preflight guard : $PREFLIGHT_GUARD"
echo "Rollback guard  : $ROLLBACK_GUARD"
echo "Lifecycle queue : $LIFECYCLE_QUEUE"
echo "Core manifests  : $CORE_MANIFEST"


echo
echo "[8/8] RESULT"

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
echo " PATCH000.40 RESULT"
echo "========================================"

echo "TypeScript errors    : $TSC_ERRORS"
echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY_PLATFORM"

echo "Identity guard       : $IDENTITY_GUARD"
echo "Preflight guard      : $PREFLIGHT_GUARD"
echo "Rollback guard       : $ROLLBACK_GUARD"
echo "Lifecycle queue      : $LIFECYCLE_QUEUE"
echo "Core manifests       : $CORE_MANIFEST"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$EMPTY_PLATFORM" -eq 0 ] \
  && echo "✓ PLATFORM FOUNDATION COMPLETE" \
  || echo "⚠ EMPTY PLATFORM FILES"

[ "$IDENTITY_GUARD" -eq 1 ] \
  && echo "✓ IDENTITY GUARD INTACT" \
  || echo "⚠ IDENTITY GUARD CONTRACT CHANGED"

[ "$PREFLIGHT_GUARD" -ge 1 ] \
  && echo "✓ PREFLIGHT GUARD INTACT" \
  || echo "⚠ PREFLIGHT GUARD MISSING"

[ "$ROLLBACK_GUARD" -ge 1 ] \
  && echo "✓ ROLLBACK GUARD INTACT" \
  || echo "⚠ ROLLBACK GUARD MISSING"

[ "$LIFECYCLE_QUEUE" -eq 1 ] \
  && echo "✓ LIFECYCLE SERIALIZATION INTACT" \
  || echo "⚠ LIFECYCLE CONTRACT CHANGED"

[ "$CORE_MANIFEST" -eq 1 ] \
  && echo "✓ CORE ENGINE REMAINS ACTIVE" \
  || echo "⚠ CORE MANIFEST CONTRACT CHANGED"

echo
echo "READINESS ONLY:"
echo "  no engine created"
echo "  no manifest added"
echo "  no provider changed"
echo "  no production source modified"

echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"
echo "main.tsx MODIFIED : NO"

echo
echo "NEXT:"
echo "Use this report to select Engine #2."
echo "Do not activate Engine #2 until candidate"
echo "dependencies and lifecycle are verified."

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.40 SELESAI"
echo "========================================"
