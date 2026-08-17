#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.35A — ROOT RUNTIME PROBE PREFLIGHT"
echo "========================================"

OUT="/tmp/patch00035a"
rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/7] ROOT COMPOSITION"

sed -n '1,220p' src/main.tsx


echo
echo "[2/7] PROVIDER CURRENT CONTRACT"

sed -n '1,280p' \
  src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx


echo
echo "[3/7] RUNTIME + BOOTSTRAP"

echo "--- PlatformRuntime ---"

sed -n '1,240p' \
  src/shared/platform/runtime/PlatformRuntime.ts

echo
echo "--- PlatformBootstrap ---"

sed -n '1,320p' \
  src/shared/platform/bootstrap/PlatformBootstrap.ts


echo
echo "[4/7] TEST ENVIRONMENT PACKAGES"

node <<'NODE'
const pkg = require("./package.json")

const deps = {
  ...(pkg.dependencies ?? {}),
  ...(pkg.devDependencies ?? {}),
}

const packages = [
  "vitest",
  "jsdom",
  "happy-dom",
  "@testing-library/react",
  "@testing-library/dom",
  "@testing-library/jest-dom",
  "react",
  "react-dom",
]

for (const name of packages) {
  console.log(
    `${name.padEnd(28)} : ${deps[name] ?? "NOT INSTALLED"}`
  )
}
NODE


echo
echo "[5/7] EXISTING TEST CONFIG"

for FILE in \
  vite.config.ts \
  vitest.config.ts \
  vitest.config.js \
  vitest.setup.ts \
  src/test/setup.ts
do
  echo
  echo "===== $FILE ====="

  if [ -f "$FILE" ]; then
    sed -n '1,300p' "$FILE"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[6/7] EXISTING TESTS"

find src \
  -type f \
  \( \
    -name '*.test.ts' -o \
    -name '*.test.tsx' -o \
    -name '*.spec.ts' -o \
    -name '*.spec.tsx' \
  \) \
  -print \
  | sort \
  | tee "$OUT/tests.txt"

TEST_COUNT=$(
  wc -l < "$OUT/tests.txt" |
  tr -d ' '
)

echo
echo "Existing tests : $TEST_COUNT"


echo
echo "[7/7] BASELINE GATES"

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

IMPORT_REFS=$(
  grep -cE \
    '^[[:space:]]*PlatformProvider,' \
    src/main.tsx || true
)

OPEN_REFS=$(
  grep -c \
    '<PlatformProvider>' \
    src/main.tsx || true
)

CLOSE_REFS=$(
  grep -c \
    '</PlatformProvider>' \
    src/main.tsx || true
)

echo
echo "========================================"
echo " PATCH000.35A RESULT"
echo "========================================"

echo "TypeScript errors      : $TSC_ERRORS"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Existing tests         : $TEST_COUNT"
echo "Platform import refs   : $IMPORT_REFS"
echo "Platform opening refs  : $OPEN_REFS"
echo "Platform closing refs  : $CLOSE_REFS"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

if \
  [ "$IMPORT_REFS" -eq 1 ] && \
  [ "$OPEN_REFS" -eq 1 ] && \
  [ "$CLOSE_REFS" -eq 1 ]
then
  echo "✓ PLATFORM ROOT CONTRACT INTACT"
else
  echo "⚠ PLATFORM ROOT CONTRACT CHANGED"
fi

echo
echo "AUDIT ONLY"
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"

echo
echo "NEXT:"
echo "PATCH000.35 — PLATFORM PROVIDER RUNTIME TEST"

echo "========================================"
echo " PATCH000.35A SELESAI"
echo "========================================"
