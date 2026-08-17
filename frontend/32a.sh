#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.32A — TEST HARNESS PREFLIGHT"
echo "========================================"

OUT="/tmp/patch00032a"
rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/6] PACKAGE SCRIPTS"
echo "========================================"

node - <<'NODE'
const pkg = require("./package.json")

console.log(
  JSON.stringify(
    pkg.scripts ?? {},
    null,
    2,
  ),
)
NODE


echo
echo "[2/6] TEST/RUNTIME PACKAGES"
echo "========================================"

node - <<'NODE'
const pkg = require("./package.json")

const deps = {
  ...(pkg.dependencies ?? {}),
  ...(pkg.devDependencies ?? {}),
}

const wanted = [
  "tsx",
  "ts-node",
  "vite-node",
  "vitest",
  "jest",
  "@vitest/runner",
  "typescript",
  "vite",
]

for (const name of wanted) {
  console.log(
    `${name.padEnd(20)} : ${deps[name] ?? "NOT INSTALLED"}`,
  )
}
NODE


echo
echo "[3/6] EXECUTABLE DISCOVERY"
echo "========================================"

for BIN in \
  node \
  npm \
  npx \
  tsc \
  tsx \
  ts-node \
  vite-node \
  vitest
do
  printf "%-12s : " "$BIN"

  if command -v "$BIN" >/dev/null 2>&1; then
    command -v "$BIN"
  elif [ -x "node_modules/.bin/$BIN" ]; then
    echo "node_modules/.bin/$BIN"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[4/6] PLATFORM CONTRACT SNAPSHOT"
echo "========================================"

for FILE in \
  src/shared/platform/contracts/Engine.ts \
  src/shared/platform/manifests/EngineManifest.ts \
  src/shared/platform/dependency/EngineDependencyGraph.ts \
  src/shared/platform/dependency/EngineDependencyResolver.ts \
  src/shared/platform/registry/DefaultEngineManager.ts \
  src/shared/platform/bootstrap/PlatformBootstrap.ts
do
  echo
  echo "===== $FILE ====="

  if [ -f "$FILE" ]; then
    sed -n '1,280p' "$FILE"
  else
    echo "NOT FOUND"
  fi
done


echo
echo "[5/6] BASELINE"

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

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"


echo
echo "[6/6] GIT SOURCE CHECK"
echo "========================================"

git status --short \
  src/shared/platform \
  src/main.tsx \
  | tee "$OUT/git-status.txt" || true


echo
echo "========================================"
echo " PATCH000.32A RESULT"
echo "========================================"

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ COMPILER CLEAN" \
  || echo "⚠ COMPILER ERRORS"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

echo
echo "SOURCE MODIFIED   : NO"
echo "PLATFORM MODIFIED : NO"

echo
echo "NEXT:"
echo "PATCH000.32 — executable lifecycle harness"
echo "will be selected from installed tooling."

echo "========================================"
echo " PATCH000.32A SELESAI"
echo "========================================"
