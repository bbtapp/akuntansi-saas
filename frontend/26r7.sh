#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.26R7 — HEADER CLIPPING FINAL FIX"
echo "========================================"

FILE="src/widgets/header/header.tsx"
BACKUP=".patch-backups/PATCH000.26R7"

mkdir -p "$BACKUP"

echo
echo "[1/5] BACKUP"

cp "$FILE" "$BACKUP/header.tsx"
echo "✓ header backed up"


echo
echo "[2/5] REPAIR BRANDING WIDTH"

python3 <<'PY'
from pathlib import Path

path = Path("src/widgets/header/header.tsx")
text = path.read_text()

text = text.replace(
    'className="hidden min-w-0 xl:block"',
    'className="hidden w-44 shrink-0 xl:block 2xl:w-52"'
)

text = text.replace(
    '''<p className="truncate text-xs leading-4 text-muted-foreground">
            Enterprise Platform • Workspace Ready
          </p>''',
    '''<p className="whitespace-nowrap text-xs leading-4 text-muted-foreground">
            Enterprise Platform
          </p>'''
)

path.write_text(text)
PY

echo "✓ branding width normalized"


echo
echo "[3/5] VERIFY HEADER"

grep -nE \
  'ERP Studio|Enterprise Platform|w-44|w-52|truncate|whitespace-nowrap' \
  "$FILE" || true


echo
echo "[4/5] TYPESCRIPT"

npx tsc -b --pretty false 2>&1 \
  | tee /tmp/patch00026r7-tsc.log || true

ERRORS=$(
  grep -c 'error TS' \
  /tmp/patch00026r7-tsc.log || true
)

echo "TypeScript errors : $ERRORS"


echo
echo "[5/5] BUILD"

BUILD_EXIT=99

if [ "$ERRORS" -eq 0 ]; then
  npm run build >/tmp/patch00026r7-build.log 2>&1
  BUILD_EXIT=$?
fi

echo "Build exit : $BUILD_EXIT"


echo
echo "========================================"
echo " PATCH000.26R7 RESULT"
echo "========================================"

echo "TypeScript errors : $ERRORS"
echo "Build exit        : $BUILD_EXIT"

if [ "$ERRORS" -eq 0 ] && [ "$BUILD_EXIT" -eq 0 ]; then

  echo
  echo "✓ TYPESCRIPT CLEAN"
  echo "✓ PRODUCTION BUILD CLEAN"
  echo "✓ HEADER BRANDING NORMALIZED"
  echo
  echo "PATCH000.26 VISUAL REPAIR COMPLETE"

else

  echo
  echo "⚠ PATCH000.26R7 requires analysis"

  tail -80 /tmp/patch00026r7-build.log \
    2>/dev/null || true

fi

echo
echo "PLATFORM MODIFIED : NO"

echo "========================================"
echo " PATCH000.26R7 SELESAI"
echo "========================================"
