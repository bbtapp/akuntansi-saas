#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.36 — PLATFORM ENGINE ACTIVATION READINESS"
echo "========================================"

OUT="/tmp/patch00036"

rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/8] ENGINE CONTRACTS"
echo "========================================"

for FILE in \
  src/shared/platform/contracts/Engine.ts \
  src/shared/platform/contracts/EngineCollection.ts \
  src/shared/platform/manifests/EngineManifest.ts \
  src/shared/platform/manifests/index.ts
do
  echo
  echo "===== $FILE ====="

  if [ -f "$FILE" ]; then
    sed -n '1,320p' "$FILE"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[2/8] PLATFORM ENGINE IMPLEMENTATIONS"
echo "========================================"

find src/shared/platform \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  | sort \
  | tee "$OUT/platform-files.txt"

echo
echo "--- engine-like declarations ---"

grep -RniE \
  'class .*Engine|implements .*Engine|EngineManifest|initialize[[:space:]]*\(|dispose[[:space:]]*\(' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  | tee "$OUT/platform-engine-hits.txt" || true


echo
echo "[3/8] APPLICATION ENGINE CANDIDATES"
echo "========================================"

grep -RniE \
  'class .*Engine|implements .*Engine|EngineManifest|engineId|engine:' \
  src/shared \
  src/modules \
  src/app \
  --include='*.ts' \
  --include='*.tsx' \
  --exclude-dir=platform \
  | tee "$OUT/application-engine-hits.txt" || true


echo
echo "[4/8] DEFAULT MANIFEST STATE"
echo "========================================"

MANIFEST_FILE="src/shared/platform/bootstrap/defaultManifests.ts"

if [ -f "$MANIFEST_FILE" ]; then
  cat "$MANIFEST_FILE"
else
  echo "NOT FOUND"
fi

DEFAULT_EMPTY=$(
  grep -cE \
    'defaultManifests:[[:space:]]*EngineManifest\[\][[:space:]]*=[[:space:]]*\[\]' \
    "$MANIFEST_FILE" 2>/dev/null || true
)

echo
echo "Default manifests empty : $DEFAULT_EMPTY"


echo
echo "[5/8] BOOTSTRAP REGISTRATION PATH"
echo "========================================"

for FILE in \
  src/shared/platform/bootstrap/PlatformBootstrap.ts \
  src/shared/platform/bootstrap/createPlatformBootstrap.ts \
  src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
  src/shared/platform/loaders/EngineLoader.ts \
  src/shared/platform/catalog/EngineCatalog.ts
do
  echo
  echo "===== $FILE ====="

  if [ -f "$FILE" ]; then
    sed -n '1,360p' "$FILE"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[6/8] MANIFEST CONSUMERS"
echo "========================================"

grep -RniE \
  'defaultManifests|registerMany|register\(' \
  src/shared/platform \
  src/main.tsx \
  --include='*.ts' \
  --include='*.tsx' \
  | tee "$OUT/manifest-consumers.txt" || true


echo
echo "[7/8] EMPTY + LEGACY AUDIT"
echo "========================================"

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo "Empty Platform files : $EMPTY"

echo
echo "--- legacy ---"

if [ -d src/shared/platform/legacy ]; then
  find src/shared/platform/legacy \
    -type f \
    -print \
    | sort

  echo
  grep -RniE \
    'Engine|Manifest|Bootstrap|Provider|Registry' \
    src/shared/platform/legacy \
    --include='*.ts' \
    --include='*.tsx' || true
else
  echo "NO LEGACY DIRECTORY"
fi


echo
echo "[8/8] BASELINE GATES"
echo "========================================"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
  "$OUT/tsc.log" || true
)

HTTP_STATUS=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

ROOT_OPEN=$(
  grep -c \
    '<PlatformProvider>' \
    src/main.tsx || true
)

ENGINE_HITS=$(
  wc -l \
    < "$OUT/application-engine-hits.txt" \
    | tr -d ' '
)

echo
echo "========================================"
echo " PATCH000.36 RESULT"
echo "========================================"

echo "TypeScript errors       : $TSC_ERRORS"
echo "Dev HTTP status         : $HTTP_STATUS"
echo "Empty Platform files    : $EMPTY"
echo "Platform root refs      : $ROOT_OPEN"
echo "Default manifests empty : $DEFAULT_EMPTY"
echo "Candidate engine hits   : $ENGINE_HITS"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

[ "$ROOT_OPEN" -eq 1 ] \
  && echo "✓ PLATFORM ROOT INTEGRATION INTACT" \
  || echo "⚠ PLATFORM ROOT CONTRACT CHANGED"

[ "$DEFAULT_EMPTY" -eq 1 ] \
  && echo "✓ DEFAULT MANIFESTS STILL EMPTY" \
  || echo "○ DEFAULT MANIFESTS NOT EMPTY"

echo
echo "AUDIT PURPOSE:"
echo "  Discover concrete Engine implementations"
echo "  Discover candidate application engines"
echo "  Verify Engine/Manifest contract"
echo "  Verify bootstrap registration path"
echo "  Preserve root runtime baseline"

echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"

echo
echo "NEXT AFTER ANALYSIS:"
echo "PATCH000.37 — FIRST ENGINE ACTIVATION"

echo "========================================"
echo " PATCH000.36 SELESAI"
echo "========================================"
