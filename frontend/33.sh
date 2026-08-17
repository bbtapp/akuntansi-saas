#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.33 — ROOT WIRING READINESS AUDIT"
echo "========================================"

OUT="/tmp/patch00033"

rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/8] PLATFORM TREE"
echo "========================================"

find src/shared/platform \
  -maxdepth 5 \
  -type f \
  | sort \
  | tee "$OUT/platform-tree.txt"


echo
echo "[2/8] ROOT APPLICATION"
echo "========================================"

echo
echo "===== src/main.tsx ====="
sed -n '1,260p' src/main.tsx

echo
echo "===== src/App.tsx ====="

if [ -f src/App.tsx ]; then
  sed -n '1,260p' src/App.tsx
else
  echo "NOT FOUND"
fi


echo
echo "[3/8] PLATFORM PROVIDER"
echo "========================================"

for FILE in \
  src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
  src/shared/platform/providers/PlatformProvider/index.ts \
  src/shared/platform/providers/index.ts \
  src/shared/platform/PlatformProvider/PlatformProvider.tsx \
  src/shared/platform/PlatformProvider/index.ts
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
echo "[4/8] CONTEXT + HOOK"
echo "========================================"

for FILE in \
  src/shared/platform/context/PlatformContext.tsx \
  src/shared/platform/context/index.ts \
  src/shared/platform/hooks/usePlatform/usePlatform.ts \
  src/shared/platform/hooks/usePlatform/index.ts \
  src/shared/platform/hooks/index.ts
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
echo "[5/8] CONTRACTS + RUNTIME"
echo "========================================"

for FILE in \
  src/shared/platform/contracts/PlatformContext.ts \
  src/shared/platform/contracts/PlatformProvider.ts \
  src/shared/platform/contracts/PlatformServices.ts \
  src/shared/platform/contracts/PlatformState.ts \
  src/shared/platform/runtime/PlatformRuntime.ts \
  src/shared/platform/bootstrap/PlatformBootstrap.ts \
  src/shared/platform/bootstrap/defaultManifests.ts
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
echo "[6/8] EXPORT GRAPH"
echo "========================================"

for FILE in \
  src/shared/platform/index.ts \
  src/shared/platform/bootstrap/index.ts \
  src/shared/platform/runtime/index.ts \
  src/shared/index.ts
do
  echo
  echo "===== $FILE ====="

  if [ -f "$FILE" ]; then
    sed -n '1,260p' "$FILE"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[7/8] LEGACY + CONSUMER AUDIT"
echo "========================================"

echo
echo "--- legacy tree ---"

if [ -d src/shared/platform/legacy ]; then
  find src/shared/platform/legacy \
    -type f \
    | sort
else
  echo "NO LEGACY DIRECTORY"
fi

echo
echo "--- Platform consumers ---"

grep -RniE \
  'PlatformProvider|usePlatform|PlatformContext|PlatformRuntime|PlatformBootstrap' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  | tee "$OUT/consumers.txt" || true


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

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

MAIN_REFS=$(
  grep -cE \
    'PlatformProvider|PlatformRuntime|PlatformBootstrap|usePlatform' \
    src/main.tsx || true
)

echo
echo "========================================"
echo " PATCH000.33 RESULT"
echo "========================================"

echo "TypeScript errors      : $TSC_ERRORS"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Empty Platform files   : $EMPTY"
echo "main.tsx Platform refs : $MAIN_REFS"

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

[ "$MAIN_REFS" -eq 0 ] \
  && echo "✓ PLATFORM NOT ROOT-WIRED" \
  || echo "○ PLATFORM ROOT REFERENCES PRESENT"

echo
echo "AUDIT ONLY"
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"
echo "main.tsx MODIFIED : NO"

echo
echo "NEXT AFTER ANALYSIS:"
echo "PATCH000.34 — PLATFORM ROOT INTEGRATION"

echo "========================================"
echo " PATCH000.33 SELESAI"
echo "========================================"
