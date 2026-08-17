#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.26R5 — VISUAL CONTRACT FINAL GATE"
echo "========================================"

BACKUP=".patch-backups/PATCH000.26R5"
FILE="src/modules/dashboard/pages/dashboard-page.tsx"

mkdir -p "$BACKUP"

echo
echo "[1/7] BACKUP"

cp "$FILE" "$BACKUP/dashboard-page.tsx"

echo "✓ backup $FILE"


echo
echo "[2/7] REMOVE DASHBOARD RESIDUAL"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/modules/dashboard/pages/dashboard-page.tsx"
)

text = path.read_text()

text = text.replace(
    'className="mt-3 text-gray-500"',
    'className="mt-3 text-muted-foreground"'
)

path.write_text(text)
PY

echo "✓ Dashboard residual migrated"


echo
echo "[3/7] ACTIVE VISUAL CONTRACT AUDIT"

FILES=(
  "src/app/layouts/app-shell.tsx"
  "src/modules/dashboard/pages/dashboard-page.tsx"
  "src/widgets/header/header.tsx"
  "src/widgets/workspace-switcher/workspace-switcher.tsx"
  "src/widgets/statusbar/StatusBarHost.tsx"
)

PATTERN='bg-white|text-gray-|text-slate-|border-slate-|bg-slate-|from-slate-|via-slate-|to-slate-'

HITS=0

for FILE in "${FILES[@]}"; do

  echo
  echo "===== $FILE ====="

  RESULT=$(
    grep -nE "$PATTERN" "$FILE" || true
  )

  if [ -n "$RESULT" ]; then

    echo "$RESULT"

    COUNT=$(
      printf '%s\n' "$RESULT" |
      grep -c . || true
    )

    HITS=$((HITS + COUNT))

  else

    echo "✓ clean"

  fi

done

echo
echo "Active hard-coded hits : $HITS"


echo
echo "[4/7] SEMANTIC TOKEN VERIFY"

SEMANTIC_PATTERN='bg-background|text-foreground|bg-card|text-card-foreground|text-muted-foreground|border-border|bg-primary|text-primary-foreground|hover:bg-muted'

SEMANTIC_HITS=0

for FILE in "${FILES[@]}"; do

  COUNT=$(
    grep -E "$SEMANTIC_PATTERN" "$FILE" |
    wc -l
  )

  SEMANTIC_HITS=$((SEMANTIC_HITS + COUNT))

done

echo "Semantic token hits : $SEMANTIC_HITS"

grep -nE "$SEMANTIC_PATTERN" \
  "${FILES[@]}" || true


echo
echo "[5/7] TYPESCRIPT GATE"

npx tsc -b --pretty false 2>&1 \
  | tee /tmp/patch00026r5-tsc.log || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    /tmp/patch00026r5-tsc.log || true
)

echo "TypeScript errors : $TSC_ERRORS"


echo
echo "[6/7] PRODUCTION BUILD GATE"

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then

  npm run build \
    >/tmp/patch00026r5-build.log 2>&1

  BUILD_EXIT=$?

else

  echo "Build skipped because TypeScript failed."

fi

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ] &&
   [ "$BUILD_EXIT" -ne 99 ]; then

  echo
  echo "----- BUILD LOG -----"

  tail -100 \
    /tmp/patch00026r5-build.log || true

fi


echo
echo "[7/7] DEV SERVER GATE"

HTTP_STATUS=$(
  curl \
    -s \
    -o /tmp/patch00026r5-http.html \
    -w "%{http_code}" \
    http://localhost:5173/dashboard \
    2>/dev/null || true
)

if [ -z "$HTTP_STATUS" ]; then
  HTTP_STATUS="000"
fi

echo "Dev HTTP status : $HTTP_STATUS"


echo
echo "========================================"
echo " PATCH000.26R5 RESULT"
echo "========================================"

echo "TypeScript errors       : $TSC_ERRORS"
echo "Build exit              : $BUILD_EXIT"
echo "Dev HTTP status         : $HTTP_STATUS"
echo "Active hard-coded hits  : $HITS"
echo "Semantic token hits     : $SEMANTIC_HITS"

echo
echo "----------------------------------------"

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$HITS" -eq 0 ]; then
  echo "✓ ACTIVE VISUAL SOURCES CLEAN"
else
  echo "⚠ HARD-CODED VISUAL TOKENS REMAIN"
fi

if [ "$HTTP_STATUS" = "200" ]; then
  echo "✓ DEV SERVER HEALTHY"
else
  echo "⚠ DEV SERVER NOT REACHABLE"
fi


if [ "$TSC_ERRORS" -eq 0 ] &&
   [ "$BUILD_EXIT" -eq 0 ] &&
   [ "$HITS" -eq 0 ]; then

  echo
  echo "========================================"
  echo "✓ PATCH000.26R5 SUCCESS"
  echo
  echo "VISUAL CONTRACT : SOURCE CLEAN"
  echo "THEME CONTRACT  : SOURCE CLEAN"
  echo "COMPILER        : CLEAN"
  echo "BUILD           : CLEAN"

  if [ "$HTTP_STATUS" = "200" ]; then
    echo "DEV SERVER      : HEALTHY"
  else
    echo "DEV SERVER      : RESTART REQUIRED"
  fi

  echo "========================================"

else

  echo
  echo "========================================"
  echo "⚠ VISUAL CONTRACT NOT READY TO FREEZE"
  echo "Do not continue to Platform."
  echo "========================================"

fi

echo
echo "SOURCE MODIFIED   : YES"
echo "PLATFORM MODIFIED : NO"

echo "========================================"
echo " PATCH000.26R5 SELESAI"
echo "========================================"
