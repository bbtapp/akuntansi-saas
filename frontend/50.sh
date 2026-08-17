#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.50 — WORKSPACE CONTEXT FOUNDATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.50"
OUT="/tmp/patch00050"

CONTEXT_FILE="src/shared/workspace/context/WorkspaceContext.tsx"
CONTEXT_INDEX="src/shared/workspace/context/index.ts"
HOOK_FILE="src/shared/workspace/hooks/useWorkspace/useWorkspace.ts"
HOOK_INDEX="src/shared/workspace/hooks/useWorkspace/index.ts"
HOOKS_INDEX="src/shared/workspace/hooks/index.ts"

ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

rm -rf "$OUT"

mkdir -p \
  "$OUT" \
  "$BACKUP/context" \
  "$BACKUP/hooks/useWorkspace"

echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_BEFORE=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_BEFORE" ] ||
  HTTP_BEFORE="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_BEFORE"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo "ERROR: dirty TypeScript baseline"
  cat "$OUT/tsc-before.log"
  exit 1
fi


echo
echo "[2/8] BACKUP"

for file in \
  "$CONTEXT_FILE" \
  "$CONTEXT_INDEX" \
  "$HOOK_FILE" \
  "$HOOK_INDEX" \
  "$HOOKS_INDEX"
do
  if [ -f "$file" ]; then
    target="$BACKUP/${file#src/shared/workspace/}"
    mkdir -p "$(dirname "$target")"
    cp "$file" "$target"
    echo "✓ backup $file"
  fi
done


echo
echo "[3/8] CREATE WORKSPACE CONTEXT"

cat > "$CONTEXT_FILE" <<'EOF'
import {
  createContext,
} from "react"

import type {
  WorkspaceContextValue,
} from "../contracts"

export const WorkspaceContext =
  createContext<WorkspaceContextValue | null>(
    null,
  )
EOF

cat > "$CONTEXT_INDEX" <<'EOF'
export * from "./WorkspaceContext"
EOF

echo "✓ WorkspaceContext created"
echo "✓ context barrel created"


echo
echo "[4/8] CREATE USEWORKSPACE HOOK"

cat > "$HOOK_FILE" <<'EOF'
import {
  useContext,
} from "react"

import {
  WorkspaceContext,
} from "../../context"

import type {
  WorkspaceContextValue,
} from "../../contracts"

export function useWorkspace():
  WorkspaceContextValue {
  const context =
    useContext(WorkspaceContext)

  if (!context) {
    throw new Error(
      "useWorkspace must be used within WorkspaceProvider",
    )
  }

  return context
}
EOF

cat > "$HOOK_INDEX" <<'EOF'
export * from "./useWorkspace"
EOF

cat > "$HOOKS_INDEX" <<'EOF'
export * from "./useWorkspace"
EOF

echo "✓ useWorkspace created"
echo "✓ hook barrels created"


echo
echo "[5/8] CONTRACT AUDIT"

echo
echo "===== WorkspaceContext ====="
cat "$CONTEXT_FILE"

echo
echo "===== useWorkspace ====="
cat "$HOOK_FILE"

CONTEXT_REFS=$(
  grep -c \
    'createContext<WorkspaceContextValue | null>' \
    "$CONTEXT_FILE" || true
)

HOOK_CONTEXT_REFS=$(
  grep -c \
    'useContext(WorkspaceContext)' \
    "$HOOK_FILE" || true
)

HOOK_GUARD_REFS=$(
  grep -c \
    'useWorkspace must be used within WorkspaceProvider' \
    "$HOOK_FILE" || true
)

EMPTY_CONTEXT=$(
  find src/shared/workspace/context \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l
)

EMPTY_HOOKS=$(
  find src/shared/workspace/hooks \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l
)

echo
echo "Context refs        : $CONTEXT_REFS"
echo "Hook context refs   : $HOOK_CONTEXT_REFS"
echo "Hook guard refs     : $HOOK_GUARD_REFS"
echo "Empty context files : $EMPTY_CONTEXT"
echo "Empty hook files    : $EMPTY_HOOKS"


echo
echo "[6/8] TEMPORARY CONTEXT TEST"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-context.test.tsx"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'EOF'
// @vitest-environment jsdom

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  cleanup,
  renderHook,
} from "@testing-library/react"

import type {
  PropsWithChildren,
} from "react"

import {
  WorkspaceContext,
} from "../context"

import type {
  WorkspaceContextValue,
} from "../contracts"

import {
  useWorkspace,
} from "../hooks"

afterEach(() => {
  cleanup()
})

describe(
  "Workspace context foundation",
  () => {
    it(
      "rejects hook usage outside provider",
      () => {
        expect(
          () => renderHook(
            () => useWorkspace(),
          ),
        ).toThrow(
          "useWorkspace must be used within WorkspaceProvider",
        )
      },
    )

    it(
      "returns context value",
      () => {
        const value:
          WorkspaceContextValue = {
            workspaces: [
              {
                id: "default",
                name: "Default Workspace",
                enabled: true,
              },
            ],
            activeWorkspace: null,
            selectWorkspace: () => undefined,
          }

        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceContext.Provider
              value={value}
            >
              {children}
            </WorkspaceContext.Provider>
          )
        }

        const {
          result,
        } = renderHook(
          () => useWorkspace(),
          {
            wrapper: Wrapper,
          },
        )

        expect(
          result.current,
        ).toBe(value)
      },
    )
  },
)
EOF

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

PROVIDER_EMPTY=$(
  find src/shared/workspace/providers \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l
)

echo
echo "========================================"
echo " PATCH000.50 RESULT"
echo "========================================"

echo "Pre TypeScript errors : $PRE_TSC_ERRORS"
echo "Test exit             : $TEST_EXIT"
echo "TypeScript errors     : $TSC_ERRORS"
echo "Build exit            : $BUILD_EXIT"
echo "Dev HTTP status       : $HTTP_STATUS"
echo
echo "Context refs          : $CONTEXT_REFS"
echo "Hook context refs     : $HOOK_CONTEXT_REFS"
echo "Hook guard refs       : $HOOK_GUARD_REFS"
echo "Empty context files   : $EMPTY_CONTEXT"
echo "Empty hook files      : $EMPTY_HOOKS"
echo "Empty provider files  : $PROVIDER_EMPTY"
echo "Engine domain imports : $ENGINE_DOMAIN_IMPORTS"

echo
echo "----------------------------------------"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ CONTEXT TESTS PASS" ||
  echo "⚠ CONTEXT TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$EMPTY_CONTEXT" -eq 0 ] &&
  echo "✓ WORKSPACE CONTEXT READY" ||
  echo "⚠ EMPTY CONTEXT FILES REMAIN"

[ "$EMPTY_HOOKS" -eq 0 ] &&
  echo "✓ USEWORKSPACE READY" ||
  echo "⚠ EMPTY HOOK FILES REMAIN"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"


if \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$CONTEXT_REFS" -eq 1 ] && \
  [ "$HOOK_CONTEXT_REFS" -eq 1 ] && \
  [ "$HOOK_GUARD_REFS" -eq 1 ] && \
  [ "$EMPTY_CONTEXT" -eq 0 ] && \
  [ "$EMPTY_HOOKS" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.50 SUCCESS"
  echo
  echo "WORKSPACE CONTRACTS : READY"
  echo "WORKSPACE REGISTRY  : READY"
  echo "WORKSPACE SERVICE   : READY"
  echo "WORKSPACE CONFIG    : READY"
  echo "WORKSPACE CONTEXT   : READY"
  echo "USEWORKSPACE        : READY"
  echo "PROVIDER RUNTIME    : NOT STARTED"
  echo "ENGINE INTEGRATION  : NOT STARTED"
  echo "========================================"

  echo
  echo "NEXT:"
  echo "PATCH000.51 — WORKSPACE PROVIDER FOUNDATION"
fi

echo
echo "NOT MODIFIED:"
echo "  WorkspaceProvider runtime"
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
echo " PATCH000.50 SELESAI"
echo "========================================"
