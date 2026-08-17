#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.29 — PLATFORM LIFECYCLE CONTRACT AUDIT"
echo "========================================"

OUT="/tmp/patch00029"
rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/8] CANONICAL PLATFORM MAP"
echo "========================================"

find src/shared/platform \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -print \
  | sort \
  | tee "$OUT/platform-files.txt"

PLATFORM_FILES=$(wc -l < "$OUT/platform-files.txt" | tr -d ' ')

EMPTY_FILES=$(find src/shared/platform \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -size 0 \
  | wc -l | tr -d ' ')

echo
echo "Platform files       : $PLATFORM_FILES"
echo "Empty platform files : $EMPTY_FILES"


echo
echo "[2/8] BOOTSTRAP CONTRACT"
echo "========================================"

for FILE in \
  src/shared/platform/bootstrap/PlatformBootstrap.ts \
  src/shared/platform/bootstrap/defaultManifests.ts \
  src/shared/platform/bootstrap/index.ts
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
echo "[3/8] MANIFEST + LOADER CONTRACT"
echo "========================================"

for FILE in \
  src/shared/platform/manifests/EngineManifest.ts \
  src/shared/platform/manifests/EngineManifestRegistry.ts \
  src/shared/platform/loaders/EngineLoader.ts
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
echo "[4/8] DEPENDENCY CONTRACT"
echo "========================================"

for FILE in \
  src/shared/platform/dependency/EngineDependency.ts \
  src/shared/platform/dependency/EngineDependencyGraph.ts \
  src/shared/platform/dependency/EngineDependencyResolver.ts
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
echo "[5/8] REGISTRY + MANAGER CONTRACT"
echo "========================================"

for FILE in \
  src/shared/platform/contracts/Engine.ts \
  src/shared/platform/contracts/EngineRegistry.ts \
  src/shared/platform/contracts/EngineManager.ts \
  src/shared/platform/registry/DefaultEngineRegistry.ts \
  src/shared/platform/registry/DefaultEngineManager.ts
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
echo "[6/8] PROVIDER + RUNTIME CONTRACT"
echo "========================================"

for FILE in \
  src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
  src/shared/platform/context/PlatformContext.tsx \
  src/shared/platform/hooks/usePlatform/usePlatform.ts \
  src/shared/platform/runtime/PlatformRuntime.ts \
  src/shared/platform/index.ts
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
echo "[7/8] APPLICATION INTEGRATION AUDIT"
echo "========================================"

echo
echo "--- main.tsx ---"

if [ -f src/main.tsx ]; then
  cat src/main.tsx
else
  echo "NOT FOUND"
fi

echo
echo "--- Platform references outside shared/platform ---"

grep -RIn \
  --include='*.ts' \
  --include='*.tsx' \
  -E \
  'PlatformProvider|PlatformRuntime|PlatformBootstrap|usePlatform|defaultManifests' \
  src \
  | grep -v '^src/shared/platform/' \
  | tee "$OUT/external-references.txt" || true

EXTERNAL_REFS=$(wc -l < "$OUT/external-references.txt" | tr -d ' ')

echo
echo "External Platform references : $EXTERNAL_REFS"

echo
echo "--- lifecycle references ---"

grep -RIn \
  --include='*.ts' \
  --include='*.tsx' \
  -E \
  'initialize|initializeAll|dispose|disposeAll|loadAll|registerMany|defaultManifests' \
  src/shared/platform \
  | tee "$OUT/lifecycle-references.txt" || true

LIFECYCLE_REFS=$(wc -l < "$OUT/lifecycle-references.txt" | tr -d ' ')

echo
echo "Lifecycle references : $LIFECYCLE_REFS"


echo
echo "[8/8] INTEGRITY GATES"
echo "========================================"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(grep -c 'error TS' "$OUT/tsc.log" || true)

BUILD_EXIT=0
npm run build \
  > "$OUT/build.log" 2>&1 || BUILD_EXIT=$?

DEV_HTTP=$(curl \
  -s \
  -o /dev/null \
  -w '%{http_code}' \
  http://localhost:5173/dashboard \
  2>/dev/null || true)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo
echo "========================================"
echo " PATCH000.29 RESULT"
echo "========================================"

echo "Platform files              : $PLATFORM_FILES"
echo "Empty Platform files        : $EMPTY_FILES"
echo "Lifecycle references        : $LIFECYCLE_REFS"
echo "External Platform references: $EXTERNAL_REFS"
echo "TypeScript errors           : $TSC_ERRORS"
echo "Build exit                  : $BUILD_EXIT"
echo "Dev HTTP status             : $DEV_HTTP"

echo
echo "----------------------------------------"

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT HAS $TSC_ERRORS ERROR(S)"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV RUNTIME HTTP $DEV_HTTP"
fi

if [ "$EMPTY_FILES" -eq 0 ]; then
  echo "✓ NO EMPTY PLATFORM FILES"
else
  echo "⚠ EMPTY PLATFORM FILES DETECTED"
fi

echo
echo "IMPORTANT:"
echo "This patch is READ-ONLY."
echo "No lifecycle integration performed."
echo "main.tsx was NOT modified."
echo "defaultManifests was NOT modified."
echo "PlatformProvider was NOT modified."

echo
echo "Audit saved to:"
echo "$OUT"

echo "========================================"
echo " PATCH000.29 SELESAI"
echo "========================================"
