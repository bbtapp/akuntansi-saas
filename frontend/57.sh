#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.57 — WORKSPACE RUNTIME SHARED OWNERSHIP CONTRACT"
echo "========================================"

OUT="/tmp/patch00057"
BACKUP=".patch-backups/PATCH000.57"

RUNTIME_DIR="src/shared/workspace/runtime"
RUNTIME="$RUNTIME_DIR/WorkspaceRuntime.ts"
OWNER="$RUNTIME_DIR/WorkspaceRuntimeOwner.ts"
BARREL="$RUNTIME_DIR/index.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
MAIN="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-runtime-owner.test.ts"

rm -rf "$OUT"
mkdir -p "$OUT" "$BACKUP"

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
  "$RUNTIME" \
  "$BARREL"
do
  if [ -f "$file" ]; then
    mkdir -p "$BACKUP/$(dirname "$file")"
    cp "$file" "$BACKUP/$file"
    echo "✓ backup $file"
  fi
done


echo
echo "[3/8] CREATE SHARED RUNTIME OWNER"

cat > "$OWNER" <<'EOF'
import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRuntime,
} from "./WorkspaceRuntime"

export class WorkspaceRuntimeOwner {
  private runtime:
    WorkspaceRuntime | null = null

  getRuntime(
    workspaces: readonly Workspace[],
  ): WorkspaceRuntime {
    if (this.runtime) {
      return this.runtime
    }

    this.runtime =
      new WorkspaceRuntime(
        workspaces,
      )

    return this.runtime
  }

  peek():
    WorkspaceRuntime | null {
    return this.runtime
  }

  reset(): void {
    this.runtime = null
  }
}

export const workspaceRuntimeOwner =
  new WorkspaceRuntimeOwner()
EOF

cat > "$BARREL" <<'EOF'
export * from "./WorkspaceRuntime"
export * from "./WorkspaceRuntimeOwner"
EOF

echo "✓ WorkspaceRuntimeOwner created"
echo "✓ runtime barrel updated"


echo
echo "[4/8] OWNERSHIP CONTRACT AUDIT"

echo
echo "===== WorkspaceRuntimeOwner ====="
cat "$OWNER"

echo
echo "===== runtime barrel ====="
cat "$BARREL"

OWNER_RUNTIME_CREATION=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$OWNER" || true
)

PROVIDER_OWNER_IMPORTS=$(
  grep -c \
    'WorkspaceRuntimeOwner\|workspaceRuntimeOwner' \
    "$PROVIDER" \
    2>/dev/null || true
)

ENGINE_OWNER_IMPORTS=$(
  grep -c \
    'WorkspaceRuntimeOwner\|workspaceRuntimeOwner' \
    "$ENGINE" \
    2>/dev/null || true
)

echo
echo "Owner runtime creation   : $OWNER_RUNTIME_CREATION"
echo "Provider owner imports   : $PROVIDER_OWNER_IMPORTS"
echo "Engine owner imports     : $ENGINE_OWNER_IMPORTS"


echo
echo "[5/8] CREATE OWNER TEST HARNESS"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'EOF'
import {
  describe,
  expect,
  it,
} from "vitest"

import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRuntimeOwner,
} from "../runtime"

const workspaces:
  readonly Workspace[] = [
    {
      id: "default",
      name: "Default Workspace",
      enabled: true,
    },
  ]

describe(
  "WorkspaceRuntimeOwner",
  () => {
    it(
      "creates a WorkspaceRuntime",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        expect(runtime).toBeDefined()

        expect(
          runtime.registry.has(
            "default",
          ),
        ).toBe(true)
      },
    )

    it(
      "returns the same runtime",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const first =
          owner.getRuntime(
            workspaces,
          )

        const second =
          owner.getRuntime(
            workspaces,
          )

        expect(second).toBe(first)
      },
    )

    it(
      "exposes runtime through peek",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        expect(
          owner.peek(),
        ).toBeNull()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        expect(
          owner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "reset releases owned runtime",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        owner.getRuntime(
          workspaces,
        )

        owner.reset()

        expect(
          owner.peek(),
        ).toBeNull()
      },
    )

    it(
      "creates a new runtime after reset",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const first =
          owner.getRuntime(
            workspaces,
          )

        owner.reset()

        const second =
          owner.getRuntime(
            workspaces,
          )

        expect(second).not.toBe(first)
      },
    )

    it(
      "preserves runtime state between consumers",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const first =
          owner.getRuntime(
            workspaces,
          )

        first.service.select(
          "default",
        )

        const second =
          owner.getRuntime(
            workspaces,
          )

        expect(
          second.service
            .getActive()?.id,
        ).toBe("default")
      },
    )
  },
)
EOF

echo "✓ owner tests created"


echo
echo "[6/8] EXECUTE OWNER TESTS"

LIST_EXIT=0

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1 ||
  LIST_EXIT=$?

cat "$OUT/list.log"

DISCOVERED=$(
  grep -c \
    'workspace-runtime-owner.test.ts >' \
    "$OUT/list.log" || true
)

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  > "$OUT/vitest.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/vitest.log"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"
echo "Vitest exit      : $TEST_EXIT"

rm -f "$TEST_FILE"
rmdir "$TEST_DIR" \
  2>/dev/null || true

echo "✓ temporary owner tests removed"


echo
echo "[7/8] ENGINEERING + ISOLATION GATES"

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

PROVIDER_DIRECT_RUNTIME=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$PROVIDER" \
    2>/dev/null || true
)

ENGINE_RUNTIME_CREATION=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_DOMAIN_IMPORTS=$(
  grep -c -E \
    'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE" \
    2>/dev/null || true
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    "$MAIN" \
    2>/dev/null || true
)

echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $HTTP_STATUS"
echo "Owner runtime creation    : $OWNER_RUNTIME_CREATION"
echo "Provider direct runtime   : $PROVIDER_DIRECT_RUNTIME"
echo "Engine runtime creation   : $ENGINE_RUNTIME_CREATION"
echo "Engine domain imports     : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs   : $MAIN_WORKSPACE_REFS"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.57 RESULT"
echo "========================================"

echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $HTTP_STATUS"
echo
echo "Owner runtime creation    : $OWNER_RUNTIME_CREATION"
echo "Provider owner imports    : $PROVIDER_OWNER_IMPORTS"
echo "Engine owner imports      : $ENGINE_OWNER_IMPORTS"
echo "Provider direct runtime   : $PROVIDER_DIRECT_RUNTIME"
echo "Engine runtime creation   : $ENGINE_RUNTIME_CREATION"
echo "Engine domain imports     : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs   : $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$DISCOVERED" -eq 6 ] &&
  echo "✓ 6 OWNER TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 6 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ RUNTIME OWNER TESTS PASS" ||
  echo "⚠ RUNTIME OWNER TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$OWNER_RUNTIME_CREATION" -eq 1 ] &&
  echo "✓ SHARED OWNER CAN CREATE ONE RUNTIME" ||
  echo "⚠ OWNER CONSTRUCTION CONTRACT INVALID"

[ "$PROVIDER_OWNER_IMPORTS" -eq 0 ] &&
  echo "✓ PROVIDER MIGRATION NOT STARTED" ||
  echo "⚠ PROVIDER OWNER MIGRATION DETECTED"

[ "$ENGINE_OWNER_IMPORTS" -eq 0 ] &&
  echo "✓ ENGINE INTEGRATION NOT STARTED" ||
  echo "⚠ ENGINE OWNER INTEGRATION DETECTED"

[ "$PROVIDER_DIRECT_RUNTIME" -eq 1 ] &&
  echo "✓ EXISTING PROVIDER OWNERSHIP PRESERVED" ||
  echo "⚠ PROVIDER BASELINE CHANGED"

[ "$ENGINE_RUNTIME_CREATION" -eq 0 ] &&
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLING DETECTED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT INTEGRATION DETECTED"


if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$DISCOVERED" -eq 6 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$OWNER_RUNTIME_CREATION" -eq 1 ] && \
  [ "$PROVIDER_OWNER_IMPORTS" -eq 0 ] && \
  [ "$ENGINE_OWNER_IMPORTS" -eq 0 ] && \
  [ "$PROVIDER_DIRECT_RUNTIME" -eq 1 ] && \
  [ "$ENGINE_RUNTIME_CREATION" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$MAIN_WORKSPACE_REFS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.57 SUCCESS"
  echo
  echo "WORKSPACE RUNTIME : CANONICAL"
  echo "SHARED OWNER      : READY"
  echo "PROVIDER          : UNCHANGED"
  echo "WORKSPACE ENGINE  : ISOLATED"
  echo "ROOT INTEGRATION  : NOT STARTED"
  echo "========================================"
fi

echo
echo "OWNERSHIP MODEL PREPARED:"
echo
echo "              WorkspaceRuntimeOwner"
echo "                       │"
echo "                       ▼"
echo "                WorkspaceRuntime"
echo "                  /          \\"
echo "                 /            \\"
echo "       WorkspaceRegistry   WorkspaceService"
echo
echo "Provider and Engine are NOT connected"
echo "to the owner in this patch."

echo
echo "MODIFIED:"
echo "  $OWNER"
echo "  $BARREL"

echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceProvider"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  legacy workspace scaffolds"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.58 — WORKSPACE PROVIDER SHARED RUNTIME MIGRATION"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.57 SELESAI"
echo "========================================"
