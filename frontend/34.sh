#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.34 — PLATFORM ROOT INTEGRATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.34"
OUT="/tmp/patch00034"
MAIN="src/main.tsx"

rm -rf "$OUT"
mkdir -p "$BACKUP" "$OUT"

echo
echo "[1/8] PRE-INTEGRATION BASELINE"

npx tsc -b --pretty false \
  > "$OUT/pre-tsc.log" 2>&1 || true

PRE_TSC=$(
  grep -c 'error TS' \
  "$OUT/pre-tsc.log" || true
)

PRE_HTTP=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$PRE_HTTP" ] ||
  PRE_HTTP="000"

PRE_REFS=$(
  grep -cE \
    'PlatformProvider|usePlatform|PlatformRuntime|PlatformBootstrap' \
    "$MAIN" || true
)

echo "TypeScript errors      : $PRE_TSC"
echo "Dev HTTP status        : $PRE_HTTP"
echo "main.tsx Platform refs : $PRE_REFS"

if [ "$PRE_TSC" -ne 0 ]; then
  echo "✗ baseline TypeScript is not clean"
  exit 1
fi

if [ "$PRE_REFS" -ne 0 ]; then
  echo "✗ Platform already referenced by main.tsx"
  echo "PATCH000.34 aborted to avoid duplicate wiring."
  exit 1
fi


echo
echo "[2/8] BACKUP"

mkdir -p "$BACKUP/src"

cp "$MAIN" \
  "$BACKUP/$MAIN"

echo "✓ backup $MAIN"


echo
echo "[3/8] ROOT-WIRE PLATFORM PROVIDER"

python3 - <<'PY'
from pathlib import Path

path = Path("src/main.tsx")
text = path.read_text()

theme_import = '''import {
  ThemeProvider,
} from "@/shared/theme"
'''

platform_import = '''import {
  PlatformProvider,
} from "@/shared/platform"

'''

if theme_import not in text:
    raise SystemExit(
        "ThemeProvider import anchor not found"
    )

text = text.replace(
    theme_import,
    platform_import + theme_import,
    1,
)

old_tree = '''  <StrictMode>
    <ThemeProvider>
      <RouterProvider router={router} />
    </ThemeProvider>
  </StrictMode>,
'''

new_tree = '''  <StrictMode>
    <PlatformProvider>
      <ThemeProvider>
        <RouterProvider router={router} />
      </ThemeProvider>
    </PlatformProvider>
  </StrictMode>,
'''

if old_tree not in text:
    raise SystemExit(
        "Root render anchor not found"
    )

text = text.replace(
    old_tree,
    new_tree,
    1,
)

path.write_text(text)
PY

echo "✓ PlatformProvider integrated"


echo
echo "[4/8] ROOT CONTRACT VERIFY"

echo
echo "===== resulting main.tsx ====="
sed -n '1,220p' "$MAIN"

echo
echo "--- Platform references ---"

POST_REFS=$(
  grep -c \
    'PlatformProvider' \
    "$MAIN" || true
)

IMPORT_REFS=$(
  grep -cE \
    '^[[:space:]]*PlatformProvider,' \
    "$MAIN" || true
)

OPEN_REFS=$(
  grep -c \
    '<PlatformProvider>' \
    "$MAIN" || true
)

CLOSE_REFS=$(
  grep -c \
    '</PlatformProvider>' \
    "$MAIN" || true
)

echo "PlatformProvider total : $POST_REFS"
echo "Import refs            : $IMPORT_REFS"
echo "Opening refs           : $OPEN_REFS"
echo "Closing refs           : $CLOSE_REFS"


echo
echo "[5/8] DEFAULT MANIFEST SAFETY"

MANIFEST_FILE="src/shared/platform/bootstrap/defaultManifests.ts"

echo "===== $MANIFEST_FILE ====="
cat "$MANIFEST_FILE"

DEFAULT_EMPTY=$(
  grep -cE \
    'defaultManifests:[[:space:]]*EngineManifest\[\][[:space:]]*=[[:space:]]*\[\]' \
    "$MANIFEST_FILE" || true
)

echo
echo "Empty default manifest declaration : $DEFAULT_EMPTY"


echo
echo "[6/8] TYPESCRIPT + BUILD GATE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
  "$OUT/tsc.log" || true
)

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  set +e

  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?

  set -e
fi

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"


echo
echo "[7/8] DEV RUNTIME GATE"

HTTP_STATUS="000"

for ATTEMPT in 1 2 3 4 5
do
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

  if [ "$HTTP_STATUS" = "200" ]; then
    break
  fi

  sleep 1
done

echo "Dev HTTP status : $HTTP_STATUS"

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
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.34 RESULT"
echo "========================================"

echo "Pre TypeScript errors  : $PRE_TSC"
echo "Pre HTTP status        : $PRE_HTTP"
echo
echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Empty Platform files   : $EMPTY"
echo
echo "Platform import refs   : $IMPORT_REFS"
echo "Platform opening refs  : $OPEN_REFS"
echo "Platform closing refs  : $CLOSE_REFS"
echo "Default manifests empty: $DEFAULT_EMPTY"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED/SKIPPED"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

if \
  [ "$IMPORT_REFS" -eq 1 ] && \
  [ "$OPEN_REFS" -eq 1 ] && \
  [ "$CLOSE_REFS" -eq 1 ]
then
  echo "✓ PLATFORM PROVIDER ROOT-WIRED ONCE"
else
  echo "⚠ PLATFORM ROOT WIRING CONTRACT FAILED"
fi

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

[ "$DEFAULT_EMPTY" -eq 1 ] \
  && echo "✓ NO DEFAULT ENGINES ACTIVATED" \
  || echo "⚠ DEFAULT MANIFEST CONTRACT CHANGED"

echo
echo "ROOT COMPOSITION:"
echo "StrictMode"
echo "└── PlatformProvider"
echo "    └── ThemeProvider"
echo "        └── RouterProvider"

echo
echo "MODIFIED:"
echo "  src/main.tsx"

echo
echo "NOT MODIFIED:"
echo "  Platform lifecycle"
echo "  Platform contracts"
echo "  defaultManifests.ts"
echo "  Theme Engine"
echo "  Router"
echo "  Studio"
echo "  Visual Contract"
echo "  LegacyPlatformComposition"

echo
echo "SOURCE MODIFIED   : YES"
echo "PLATFORM MODIFIED : NO"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.35 — PLATFORM ROOT RUNTIME PROBE"

echo "========================================"
echo " PATCH000.34 SELESAI"
echo "========================================"
