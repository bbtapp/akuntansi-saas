#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.61D — PLATFORM ACTIVATION PATH DIAGNOSTIC"
echo "========================================"

OUT="/tmp/patch00061d"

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
echo "[2/8] PLATFORM RUNTIME"

find src/shared/platform \
  -type f \
  \( -name '*PlatformRuntime*' \
     -o -name '*runtime*' \) \
  -print

echo
echo "===== PlatformRuntime source ====="

PLATFORM_RUNTIME=$(
  find src/shared/platform \
    -type f \
    -name 'PlatformRuntime.ts' \
    -print \
    -quit
)

if [ -n "$PLATFORM_RUNTIME" ]; then
  echo "FILE: $PLATFORM_RUNTIME"
  sed -n '1,260p' "$PLATFORM_RUNTIME"
else
  echo "⚠ PlatformRuntime.ts not found"
fi

echo
echo "[3/8] PLATFORM BOOTSTRAP"

find src/shared/platform \
  -type f \
  \( -name '*PlatformBootstrap*' \
     -o -name '*Bootstrap*' \) \
  -print

echo
echo "===== PlatformBootstrap source ====="

PLATFORM_BOOTSTRAP=$(
  find src/shared/platform \
    -type f \
    -name 'PlatformBootstrap.ts' \
    -print \
    -quit
)

if [ -n "$PLATFORM_BOOTSTRAP" ]; then
  echo "FILE: $PLATFORM_BOOTSTRAP"
  sed -n '1,300p' "$PLATFORM_BOOTSTRAP"
else
  echo "⚠ PlatformBootstrap.ts not found"
fi

echo
echo "[4/8] DEFAULT MANIFEST ACTIVATION PATH"

echo "===== defaultManifests ====="

if [ -f \
  src/shared/platform/bootstrap/defaultManifests.ts ]; then
  sed -n '1,260p' \
    src/shared/platform/bootstrap/defaultManifests.ts
else
  echo "⚠ defaultManifests.ts not found"
fi

echo
echo "===== references ====="

grep -R -n -E \
  'defaultManifests|loadManifest|loadManifests|manifest|bootstrap|start\(' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null |
  tee "$OUT/activation-refs.log" ||
  true

echo
echo "[5/8] ENGINE LOADER + MANAGER"

for FILE in \
  $(find src/shared/platform \
      -type f \
      \( -name 'EngineLoader.ts' \
         -o -name 'EngineManager.ts' \
         -o -name 'EngineRegistry.ts' \) \
      | sort)
do
  echo
  echo "===== $FILE ====="
  sed -n '1,320p' "$FILE"
done

echo
echo "[6/8] PLATFORM PROVIDER + EXISTING TEST CONTRACTS"

echo
echo "===== PlatformProvider ====="

PROVIDER=$(
  find src/shared/platform \
    -type f \
    \( -name 'PlatformProvider.tsx' \
       -o -name 'PlatformProvider.ts' \) \
    -print \
    -quit
)

if [ -n "$PROVIDER" ]; then
  echo "FILE: $PROVIDER"
  sed -n '1,320p' "$PROVIDER"
else
  echo "⚠ PlatformProvider not found"
fi

echo
echo "===== Existing platform runtime tests ====="

grep -R -n -E \
  'new PlatformRuntime|new PlatformBootstrap|defaultManifests|registry\.get|runtime\.start|bootstrap\.start' \
  src/shared/platform \
  --include='*.test.ts' \
  --include='*.test.tsx' \
  --include='*.spec.ts' \
  --include='*.spec.tsx' \
  2>/dev/null |
  tee "$OUT/test-contracts.log" ||
  true

echo
echo "[7/8] CONSTRUCTOR + START CONTRACT"

if [ -n "$PLATFORM_RUNTIME" ]; then
  echo "===== PlatformRuntime key lines ====="

  grep -n -A15 -B5 -E \
    'constructor|start\(|stop\(|bootstrap' \
    "$PLATFORM_RUNTIME" || true
fi

if [ -n "$PLATFORM_BOOTSTRAP" ]; then
  echo
  echo "===== PlatformBootstrap key lines ====="

  grep -n -A20 -B5 -E \
    'constructor|start\(|stop\(|initialize|manifest|loader|registry' \
    "$PLATFORM_BOOTSTRAP" || true
fi

echo
echo "[8/8] RESULT"

DEFAULT_REFS=$(
  grep -R -l \
    'defaultManifests' \
    src/shared/platform \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l |
  tr -d ' '
)

WORKSPACE_MANIFEST=$(
  grep -c \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    2>/dev/null || true
)

ENGINE_ADAPTER=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    2>/dev/null || true
)

echo
echo "========================================"
echo " PATCH000.61D RESULT"
echo "========================================"
echo "TypeScript errors       : $TSC_ERRORS"
echo "Dev HTTP status         : $HTTP_STATUS"
echo "defaultManifests users  : $DEFAULT_REFS"
echo "Workspace manifest      : $WORKSPACE_MANIFEST"
echo "Workspace adapter       : $ENGINE_ADAPTER"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$WORKSPACE_MANIFEST" -eq 1 ] &&
  echo "✓ WORKSPACE MANIFEST EXISTS" ||
  echo "⚠ WORKSPACE MANIFEST INVALID"

[ "$ENGINE_ADAPTER" -eq 1 ] &&
  echo "✓ WORKSPACE ENGINE ADAPTER EXISTS" ||
  echo "⚠ WORKSPACE ENGINE ADAPTER INVALID"

echo
echo "DIAGNOSTIC QUESTION:"
echo
echo "  What is the canonical activation path?"
echo
echo "  Does PlatformRuntime.start():"
echo "    A. activate PlatformBootstrap directly,"
echo "    B. require manifests/bootstrap preparation first,"
echo "    C. receive an already configured bootstrap,"
echo "    D. delegate activation elsewhere?"
echo
echo "NO SOURCE MODIFIED."
echo "NO TEST HARNESS CREATED."
echo "NO PLATFORM REPAIR APPLIED."
echo "NO WORKSPACE REPAIR APPLIED."

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.61D SELESAI"
echo "========================================"
