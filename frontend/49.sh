#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.49 — WORKSPACE CONFIG FOUNDATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.49"
OUT="/tmp/patch00049"

CONFIG_FILE="src/shared/workspace/config/workspaces.ts"
INDEX_FILE="src/shared/workspace/config/index.ts"

ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

rm -rf "$OUT"
mkdir -p \
  "$OUT" \
  "$BACKUP/config"


echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_STATUS_BEFORE=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS_BEFORE" ] ||
  HTTP_STATUS_BEFORE="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS_BEFORE"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo
  echo "ERROR: baseline TypeScript is dirty."
  cat "$OUT/tsc-before.log"
  exit 1
fi


echo
echo "[2/8] BACKUP"

for file in \
  "$CONFIG_FILE" \
  "$INDEX_FILE"
do
  if [ -f "$file" ]; then
    cp "$file" \
      "$BACKUP/config/$(basename "$file")"

    echo "✓ backup $file"
  fi
done


echo
echo "[3/8] CREATE WORKSPACE CONFIG"

cat > "$CONFIG_FILE" <<'EOF'
import type {
  Workspace,
} from "../contracts"

export const defaultWorkspaces:
  readonly Workspace[] = [
    {
      id: "default",
      name: "Default Workspace",
      enabled: true,
    },
  ]
EOF

cat > "$INDEX_FILE" <<'EOF'
export * from "./workspaces"
EOF

echo "✓ default workspace config created"
echo "✓ config barrel created"


echo
echo "[4/8] CONFIG CONTRACT AUDIT"

echo
echo "===== workspaces.ts ====="
cat "$CONFIG_FILE"

echo
echo "===== index.ts ====="
cat "$INDEX_FILE"

DEFAULT_ID_HITS=$(
  grep -c 'id: "default"' \
    "$CONFIG_FILE" || true
)

DEFAULT_ENABLED_HITS=$(
  grep -c 'enabled: true' \
    "$CONFIG_FILE" || true
)

BARREL_HITS=$(
  grep -c \
    'export \* from "./workspaces"' \
    "$INDEX_FILE" || true
)

EMPTY_CONFIG_FILES=$(
  find src/shared/workspace/config \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l
)

echo
echo "Default id refs      : $DEFAULT_ID_HITS"
echo "Default enabled refs : $DEFAULT_ENABLED_HITS"
echo "Barrel refs          : $BARREL_HITS"
echo "Empty config files   : $EMPTY_CONFIG_FILES"


echo
echo "[5/8] CREATE TEMPORARY CONFIG TEST"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-config.test.ts"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'EOF'
import {
  describe,
  expect,
  it,
} from "vitest"

import {
  defaultWorkspaces,
} from "../config"

describe(
  "Workspace config",
  () => {
    it(
      "contains a default workspace",
      () => {
        expect(
          defaultWorkspaces,
        ).toHaveLength(1)

        expect(
          defaultWorkspaces[0]?.id,
        ).toBe("default")
      },
    )

    it(
      "provides a workspace name",
      () => {
        expect(
          defaultWorkspaces[0]?.name,
        ).toBe("Default Workspace")
      },
    )

    it(
      "enables the default workspace",
      () => {
        expect(
          defaultWorkspaces[0]?.enabled,
        ).toBe(true)
      },
    )

    it(
      "contains unique workspace ids",
      () => {
        const ids =
          defaultWorkspaces.map(
            workspace =>
              workspace.id,
          )

        expect(
          new Set(ids).size,
        ).toBe(ids.length)
      },
    )
  },
)
EOF

echo "✓ temporary config tests created"


echo
echo "[6/8] EXECUTE CONFIG TESTS"

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  > "$OUT/vitest.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/vitest.log"

rm -f "$TEST_FILE"

rmdir "$TEST_DIR" \
  2>/dev/null || true

echo
echo "Vitest exit : $TEST_EXIT"


echo
echo "[7/8] TYPESCRIPT + BUILD + RUNTIME"

npx tsc -b --pretty false \
  > "$OUT/tsc-after.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-after.log" || true
)

BUILD_EXIT=0

npm run build \
  > "$OUT/build.log" 2>&1 ||
  BUILD_EXIT=$?

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$TSC_ERRORS" -ne 0 ]; then
  echo
  echo "===== TYPESCRIPT FAILURE ====="
  cat "$OUT/tsc-after.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  echo
  echo "===== BUILD FAILURE ====="
  tail -n 100 "$OUT/build.log"
fi


echo
echo "[8/8] ISOLATION + RESULT"

ENGINE_DOMAIN_IMPORTS=0

if [ -f "$ENGINE_FILE" ]; then
  ENGINE_DOMAIN_IMPORTS=$(
    grep -c -E \
      'shared/workspace|shared/workspaces|@/workspaces' \
      "$ENGINE_FILE" \
      2>/dev/null || true
  )
fi

[ -n "$ENGINE_DOMAIN_IMPORTS" ] ||
  ENGINE_DOMAIN_IMPORTS=0

LEGACY_CHANGES=$(
  git status --short -- \
    src/shared/workspaces \
    src/workspaces \
    | wc -l
)

MAIN_CHANGES=$(
  git status --short -- \
    src/main.tsx \
    | wc -l
)

echo
echo "========================================"
echo " PATCH000.49 RESULT"
echo "========================================"

echo "Pre TypeScript errors : $PRE_TSC_ERRORS"
echo "Test exit             : $TEST_EXIT"
echo "TypeScript errors     : $TSC_ERRORS"
echo "Build exit            : $BUILD_EXIT"
echo "Dev HTTP status       : $HTTP_STATUS"
echo
echo "Default id refs       : $DEFAULT_ID_HITS"
echo "Default enabled refs  : $DEFAULT_ENABLED_HITS"
echo "Barrel refs           : $BARREL_HITS"
echo "Empty config files    : $EMPTY_CONFIG_FILES"
echo "Engine domain imports : $ENGINE_DOMAIN_IMPORTS"
echo "Legacy status entries : $LEGACY_CHANGES"
echo "main.tsx status       : $MAIN_CHANGES"

echo
echo "----------------------------------------"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ CONFIG TESTS PASS" ||
  echo "⚠ CONFIG TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$EMPTY_CONFIG_FILES" -eq 0 ] &&
  echo "✓ WORKSPACE CONFIG IMPLEMENTED" ||
  echo "⚠ EMPTY CONFIG FILES REMAIN"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"


if \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$DEFAULT_ID_HITS" -eq 1 ] && \
  [ "$DEFAULT_ENABLED_HITS" -eq 1 ] && \
  [ "$BARREL_HITS" -eq 1 ] && \
  [ "$EMPTY_CONFIG_FILES" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.49 SUCCESS"
  echo
  echo "WORKSPACE CONTRACTS : READY"
  echo "WORKSPACE REGISTRY  : READY"
  echo "WORKSPACE SERVICE   : READY"
  echo "WORKSPACE CONFIG    : READY"
  echo "ENGINE INTEGRATION  : NOT STARTED"
  echo "========================================"

  echo
  echo "DOMAIN STACK:"
  echo
  echo "defaultWorkspaces"
  echo "       ↓"
  echo "WorkspaceRegistry"
  echo "       ↓"
  echo "WorkspaceService"
  echo
  echo "NEXT:"
  echo "PATCH000.50 — WORKSPACE CONTEXT FOUNDATION"
fi

echo
echo "NOT MODIFIED:"
echo "  WorkspaceContext runtime"
echo "  WorkspaceProvider runtime"
echo "  useWorkspace"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  legacy workspace scaffolds"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.49 SELESAI"
echo "========================================"
