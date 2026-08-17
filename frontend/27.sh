#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.27 — PLATFORM LIFECYCLE PRE-FLIGHT"
echo "========================================"

OUT="/tmp/patch00027"
mkdir -p "$OUT"

show() {
  FILE="$1"

  echo
  echo "========================================"
  echo "FILE: $FILE"
  echo "========================================"

  if [ -f "$FILE" ]; then
    sed -n '1,420p' "$FILE"
  else
    echo "NOT FOUND"
  fi
}


echo
echo "[1/8] PLATFORM FILE MAP"

find src/shared/platform \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -printf '%p | %s bytes\n' \
  | sort \
  | tee "$OUT/files.txt"

TOTAL=$(
  wc -l < "$OUT/files.txt"
)

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l
)

echo
echo "Platform source files : $TOTAL"
echo "Empty platform files  : $EMPTY"


echo
echo "[2/8] PUBLIC EXPORT GRAPH"

for FILE in \
  src/shared/platform/index.ts \
  src/shared/platform/providers/index.ts \
  src/shared/platform/PlatformProvider/index.ts \
  src/shared/platform/providers/PlatformProvider/index.ts \
  src/shared/platform/bootstrap/index.ts \
  src/shared/platform/context/index.ts \
  src/shared/platform/contracts/index.ts \
  src/shared/platform/hooks/index.ts \
  src/shared/platform/registry/index.ts \
  src/shared/platform/runtime/index.ts \
  src/shared/platform/manifests/index.ts
do
  show "$FILE"
done


echo
echo "[3/8] PLATFORM PROVIDER IMPLEMENTATIONS"

find src/shared/platform \
  -type f \
  \( \
    -name 'PlatformProvider.ts' -o \
    -name 'PlatformProvider.tsx' \
  \) \
  -print \
  | sort \
  | tee "$OUT/providers.txt"

PROVIDERS=$(
  wc -l < "$OUT/providers.txt"
)

echo
echo "PlatformProvider implementations : $PROVIDERS"

while IFS= read -r FILE
do
  [ -n "$FILE" ] && show "$FILE"
done < "$OUT/providers.txt"


echo
echo "[4/8] BOOTSTRAP + RUNTIME"

for FILE in \
  src/shared/platform/bootstrap/PlatformBootstrap.ts \
  src/shared/platform/bootstrap/defaultManifests.ts \
  src/shared/platform/runtime/PlatformRuntime.ts \
  src/shared/platform/context/PlatformContext.ts \
  src/shared/platform/context/PlatformContext.tsx \
  src/shared/platform/hooks/usePlatform/usePlatform.ts
do
  show "$FILE"
done


echo
echo "[5/8] ENGINE CONTRACT + REGISTRY"

for FILE in \
  src/shared/platform/contracts/Engine.ts \
  src/shared/platform/contracts/EngineDescriptor.ts \
  src/shared/platform/contracts/PlatformContext.ts \
  src/shared/platform/contracts/PlatformState.ts \
  src/shared/platform/registry/EngineRegistry.ts \
  src/shared/platform/registry/EngineManager.ts \
  src/shared/platform/registry/EngineCollection.ts
do
  show "$FILE"
done


echo
echo "[6/8] LIFECYCLE + MANIFEST SEARCH"

grep -RniE \
  'initialize[[:space:]]*\(|dispose[[:space:]]*\(|start[[:space:]]*\(|stop[[:space:]]*\(|defaultManifests|registerMany|register[[:space:]]*\(' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/lifecycle.txt" || true

LIFECYCLE_HITS=$(
  grep -c . "$OUT/lifecycle.txt" || true
)

echo
echo "Lifecycle references : $LIFECYCLE_HITS"


echo
echo "[7/8] APPLICATION INTEGRATION SEARCH"

grep -RniE \
  'PlatformProvider|usePlatform|PlatformRuntime|PlatformBootstrap|PlatformContext' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | grep -v '^src/shared/platform/' \
  | tee "$OUT/consumers.txt" || true

CONSUMERS=$(
  grep -c . "$OUT/consumers.txt" || true
)

echo
echo "External Platform references : $CONSUMERS"

echo
echo "--- application root ---"

show src/main.tsx

echo
echo "--- provider composition references ---"

grep -RniE \
  'ThemeProvider|LayoutProvider|NavigationProvider|PermissionProvider|AuthorizationProvider|WorkspaceProvider|PlatformProvider' \
  src/main.tsx \
  src/app \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | tee "$OUT/provider-graph.txt" || true


echo
echo "[8/8] INTEGRITY GATES"

npx tsc -b --pretty false 2>&1 \
  | tee "$OUT/tsc.log" || true

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/tsc.log" || true
)

HTTP_STATUS=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

echo
echo "========================================"
echo " PATCH000.27 RESULT"
echo "========================================"

echo "Platform files              : $TOTAL"
echo "Empty Platform files        : $EMPTY"
echo "PlatformProvider impls      : $PROVIDERS"
echo "Lifecycle references        : $LIFECYCLE_HITS"
echo "External Platform references: $CONSUMERS"
echo "TypeScript errors           : $TSC_ERRORS"
echo "Dev HTTP status             : $HTTP_STATUS"

echo
echo "----------------------------------------"

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ COMPILER BASELINE PRESERVED"
else
  echo "⚠ COMPILER REGRESSION"
fi

if [ "$HTTP_STATUS" = "200" ]; then
  echo "✓ DEV RUNTIME PRESERVED"
else
  echo "⚠ DEV SERVER NOT REACHABLE"
fi

if [ "$PROVIDERS" -gt 1 ]; then
  echo "⚠ MULTIPLE PLATFORM PROVIDERS DETECTED"
else
  echo "✓ SINGLE PLATFORM PROVIDER"
fi

if [ "$EMPTY" -gt 0 ]; then
  echo "⚠ EMPTY PLATFORM SKELETONS DETECTED"
else
  echo "✓ NO EMPTY PLATFORM SKELETONS"
fi

echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"
echo
echo "Audit saved to:"
echo "$OUT"

echo "========================================"
echo " PATCH000.27 SELESAI"
echo "========================================"
