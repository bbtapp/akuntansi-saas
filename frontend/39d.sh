#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.39D — ENGINE ACTIVATION AUDIT"
echo "========================================"

OUT="/tmp/patch00039d"
rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/7] COMPILER BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/tsc.log" || true
)

echo "TypeScript errors : $TSC_ERRORS"


echo
echo "[2/7] PLATFORM CONTRACTS"

for FILE in \
  src/shared/platform/contracts/Engine.ts \
  src/shared/platform/manifests/EngineManifest.ts
do
  echo
  echo "===== $FILE ====="

  if [ -f "$FILE" ]; then
    cat "$FILE"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[3/7] ACTIVATION PIPELINE"

for FILE in \
  src/shared/platform/catalog/EngineCatalog.ts \
  src/shared/platform/loaders/EngineLoader.ts \
  src/shared/platform/registry/DefaultEngineRegistry.ts \
  src/shared/platform/registry/DefaultEngineManager.ts \
  src/shared/platform/bootstrap/PlatformBootstrap.ts \
  src/shared/platform/runtime/PlatformRuntime.ts
do
  echo
  echo "===== $FILE ====="

  if [ -f "$FILE" ]; then
    cat "$FILE"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[4/7] MANIFESTS + ENGINES"

echo
echo "===== defaultManifests ====="
cat \
  src/shared/platform/bootstrap/defaultManifests.ts \
  2>/dev/null || true

echo
echo "===== engine files ====="

find src/shared/platform/engines \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -print \
  | sort

echo
echo "===== engine identity refs ====="

grep -RInE \
  'readonly id|id =|dependsOn|enabled:|engine:' \
  src/shared/platform/engines \
  src/shared/platform/bootstrap/defaultManifests.ts \
  2>/dev/null || true


echo
echo "[5/7] GUARD INVENTORY"

grep -RInE \
  'already registered|Missing engine dependency|Disabled engine dependency|Circular|circular|manifest\.id|engine\.id|dependsOn|enabled' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  > "$OUT/guards.log" || true

cat "$OUT/guards.log"

DUPLICATE_GUARDS=$(
  grep -c \
    'already registered' \
    "$OUT/guards.log" || true
)

MISSING_DEP_GUARDS=$(
  grep -c \
    'Missing engine dependency' \
    "$OUT/guards.log" || true
)

DISABLED_DEP_GUARDS=$(
  grep -c \
    'Disabled engine dependency' \
    "$OUT/guards.log" || true
)

IDENTITY_REFS=$(
  grep -c \
    'engine\.id' \
    "$OUT/guards.log" || true
)

echo
echo "Duplicate guards      : $DUPLICATE_GUARDS"
echo "Missing dep guards    : $MISSING_DEP_GUARDS"
echo "Disabled dep guards   : $DISABLED_DEP_GUARDS"
echo "engine.id guard refs  : $IDENTITY_REFS"


echo
echo "[6/7] RUNTIME BASELINE"

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

CORE_MANIFESTS=$(
  grep -c \
    'id: "core"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    2>/dev/null || true
)

echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY"
echo "Core manifests       : $CORE_MANIFESTS"


echo
echo "[7/7] RESULT"

echo
echo "========================================"
echo " PATCH000.39D RESULT"
echo "========================================"

echo "TypeScript errors     : $TSC_ERRORS"
echo "Dev HTTP status       : $HTTP_STATUS"
echo "Empty Platform files  : $EMPTY"
echo "Core manifests        : $CORE_MANIFESTS"
echo "Duplicate guards      : $DUPLICATE_GUARDS"
echo "Missing dep guards    : $MISSING_DEP_GUARDS"
echo "Disabled dep guards   : $DISABLED_DEP_GUARDS"
echo "engine.id guard refs  : $IDENTITY_REFS"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT BASELINE CLEAN" \
  || echo "⚠ TYPESCRIPT BASELINE DIRTY"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

echo
echo "AUDIT QUESTIONS:"
echo "  1. Is manifest.id validated against engine.id?"
echo "  2. Where is engine identity authoritative?"
echo "  3. Are dependencies validated before registration?"
echo "  4. Can partial loading leave registry state behind?"
echo "  5. Are disabled manifests excluded safely?"
echo "  6. Can activation scale beyond CoreEngine?"
echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"
echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.39D SELESAI"
echo "========================================"
