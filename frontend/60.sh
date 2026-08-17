#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.60 — WORKSPACE ENGINE SHARED RUNTIME ADAPTER"
echo "========================================"

OUT="/tmp/patch00060"
BACKUP=".patch-backups/PATCH000.60"

ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
MAIN="src/main.tsx"

rm -rf "$OUT"
mkdir -p "$OUT"
mkdir -p "$BACKUP"

echo
echo "[1/9] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo "✗ baseline TypeScript dirty"
  cat "$OUT/tsc-before.log"
  exit 1
fi

echo
echo "[2/9] BACKUP"

cp "$ENGINE" \
  "$BACKUP/WorkspaceEngine.ts"

echo "✓ WorkspaceEngine backed up"

echo
echo "[3/9] INSTALL SHARED RUNTIME ADAPTER"

cat > "$ENGINE" <<'TS'
import type {
  Engine,
} from "../../contracts"

import {
  defaultWorkspaces,
  workspaceRuntimeOwner,
} from "../../../workspace"

import type {
  WorkspaceRuntime,
} from "../../../workspace"

export class WorkspaceEngine
  implements Engine {

  readonly id = "workspace"

  readonly name = "Workspace Engine"

  private initialized = false

  private runtime:
    WorkspaceRuntime | null = null

  get isInitialized(): boolean {
    return this.initialized
  }

  get workspaceRuntime():
    WorkspaceRuntime | null {
    return this.runtime
  }

  initialize(): void {
    if (this.initialized) {
      return
    }

    this.runtime =
      workspaceRuntimeOwner.getRuntime(
        defaultWorkspaces,
      )

    this.initialized = true
  }

  dispose(): void {
    if (!this.initialized) {
      return
    }

    this.runtime = null
    this.initialized = false
  }
}
TS

echo "✓ WorkspaceEngine connected to shared runtime owner"

echo
echo "[4/9] ADAPTER CONTRACT AUDIT"

cat "$ENGINE"

ENGINE_OWNER_REFS=$(
  grep -c \
    'workspaceRuntimeOwner' \
    "$ENGINE" || true
)

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" || true
)

ENGINE_DIRECT_RUNTIME=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$ENGINE" || true
)

ENGINE_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" || true
)

ENGINE_DEFAULT_CONFIG=$(
  grep -c \
    'defaultWorkspaces' \
    "$ENGINE" || true
)

echo
echo "Engine owner refs       : $ENGINE_OWNER_REFS"
echo "Engine getRuntime refs  : $ENGINE_GET_RUNTIME"
echo "Engine direct runtime   : $ENGINE_DIRECT_RUNTIME"
echo "Engine owner reset refs : $ENGINE_RESET_REFS"
echo "Engine default config   : $ENGINE_DEFAULT_CONFIG"

echo
echo "[5/9] CREATE ADAPTER TEST HARNESS"

TEST_DIR="src/shared/platform/__tests__"
TEST_FILE="$TEST_DIR/workspace-engine-shared-runtime.test.ts"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'TS'
import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  defaultWorkspaces,
  workspaceRuntimeOwner,
} from "../../workspace"

import {
  WorkspaceEngine,
} from "../engines/workspace"

describe(
  "WorkspaceEngine shared runtime adapter",
  () => {
    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "resolves runtime through shared owner",
      () => {
        const engine =
          new WorkspaceEngine()

        engine.initialize()

        expect(
          engine.workspaceRuntime,
        ).toBe(
          workspaceRuntimeOwner.peek(),
        )
      },
    )

    it(
      "shares runtime with another owner consumer",
      () => {
        const providerRuntime =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        const engine =
          new WorkspaceEngine()

        engine.initialize()

        expect(
          engine.workspaceRuntime,
        ).toBe(providerRuntime)
      },
    )

    it(
      "does not create a second runtime",
      () => {
        const first =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        const engine =
          new WorkspaceEngine()

        engine.initialize()

        const second =
          workspaceRuntimeOwner.peek()

        expect(second).toBe(first)
        expect(
          engine.workspaceRuntime,
        ).toBe(first)
      },
    )

    it(
      "is idempotent on initialize",
      () => {
        const engine =
          new WorkspaceEngine()

        engine.initialize()

        const runtime =
          engine.workspaceRuntime

        engine.initialize()

        expect(
          engine.workspaceRuntime,
        ).toBe(runtime)

        expect(
          engine.isInitialized,
        ).toBe(true)
      },
    )

    it(
      "releases engine reference on dispose",
      () => {
        const engine =
          new WorkspaceEngine()

        engine.initialize()

        const runtime =
          workspaceRuntimeOwner.peek()

        engine.dispose()

        expect(
          engine.workspaceRuntime,
        ).toBeNull()

        expect(
          engine.isInitialized,
        ).toBe(false)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "does not reset shared owner on dispose",
      () => {
        const engine =
          new WorkspaceEngine()

        engine.initialize()

        const runtime =
          workspaceRuntimeOwner.peek()

        engine.dispose()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "supports initialize dispose initialize",
      () => {
        const engine =
          new WorkspaceEngine()

        engine.initialize()

        const first =
          engine.workspaceRuntime

        engine.dispose()
        engine.initialize()

        expect(
          engine.workspaceRuntime,
        ).toBe(first)

        expect(
          engine.isInitialized,
        ).toBe(true)
      },
    )
  },
)
TS

echo "✓ temporary adapter tests created"

echo
echo "[6/9] EXECUTE ADAPTER TESTS"

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1

LIST_EXIT=$?

cat "$OUT/list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-engine-shared-runtime.test.ts' \
    "$OUT/list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$OUT/test.log" 2>&1

TEST_EXIT=$?

cat "$OUT/test.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary adapter tests removed"

echo
echo "[7/9] TYPESCRIPT + BUILD GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

npm run build \
  > "$OUT/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

if [ "$TSC_ERRORS" -ne 0 ]; then
  echo
  cat "$OUT/tsc.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  echo
  cat "$OUT/build.log"
fi

echo
echo "[8/9] OWNERSHIP + ISOLATION GATES"

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

RUNTIME_CREATIONS_TOTAL=$(
  grep -R -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l |
  tr -d ' '
)

REGISTRY_CREATIONS_TOTAL=$(
  grep -R -E \
    '^[[:space:]]*new WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l |
  tr -d ' '
)

SERVICE_CREATIONS_TOTAL=$(
  grep -R -E \
    '^[[:space:]]*new WorkspaceService[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l |
  tr -d ' '
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" || true
)

PROVIDER_DIRECT_RUNTIME=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$PROVIDER" || true
)

OWNER_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$OWNER" || true
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    "$MAIN" \
    2>/dev/null || true
)

echo "Dev HTTP status         : $HTTP_STATUS"
echo "Runtime creations total : $RUNTIME_CREATIONS_TOTAL"
echo "Registry creations total: $REGISTRY_CREATIONS_TOTAL"
echo "Service creations total : $SERVICE_CREATIONS_TOTAL"
echo "Owner runtime creation  : $OWNER_RUNTIME_CREATION"
echo "Provider getRuntime refs: $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime : $PROVIDER_DIRECT_RUNTIME"
echo "main.tsx workspace refs : $MAIN_WORKSPACE_REFS"

echo
echo "[9/9] RESULT"

SUCCESS=1

if \
  [ "$LIST_EXIT" -ne 0 ] || \
  [ "$TESTS_DISCOVERED" -ne 7 ] || \
  [ "$TEST_EXIT" -ne 0 ] || \
  [ "$TSC_ERRORS" -ne 0 ] || \
  [ "$BUILD_EXIT" -ne 0 ] || \
  [ "$HTTP_STATUS" != "200" ] || \
  [ "$ENGINE_GET_RUNTIME" -ne 1 ] || \
  [ "$ENGINE_DIRECT_RUNTIME" -ne 0 ] || \
  [ "$ENGINE_RESET_REFS" -ne 0 ] || \
  [ "$RUNTIME_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$REGISTRY_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$SERVICE_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$OWNER_RUNTIME_CREATION" -ne 1 ] || \
  [ "$PROVIDER_GET_RUNTIME" -ne 1 ] || \
  [ "$PROVIDER_DIRECT_RUNTIME" -ne 0 ] || \
  [ "$MAIN_WORKSPACE_REFS" -ne 0 ]
then
  SUCCESS=0
fi

echo
echo "========================================"
echo " PATCH000.60 RESULT"
echo "========================================"

echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $TESTS_DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TSC_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $HTTP_STATUS"
echo
echo "Engine owner refs        : $ENGINE_OWNER_REFS"
echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Engine direct runtime    : $ENGINE_DIRECT_RUNTIME"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo
echo "Runtime creations total  : $RUNTIME_CREATIONS_TOTAL"
echo "Registry creations total : $REGISTRY_CREATIONS_TOTAL"
echo "Service creations total  : $SERVICE_CREATIONS_TOTAL"
echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime  : $PROVIDER_DIRECT_RUNTIME"
echo "main.tsx workspace refs  : $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  [ "$TESTS_DISCOVERED" -eq 7 ] &&
  echo "✓ 7 ADAPTER TESTS DISCOVERED" ||
  echo "⚠ TEST DISCOVERY INVALID"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ SHARED RUNTIME ADAPTER TESTS PASS" ||
  echo "⚠ ADAPTER TESTS FAILED"

[ "$ENGINE_GET_RUNTIME" -eq 1 ] &&
  [ "$ENGINE_DIRECT_RUNTIME" -eq 0 ] &&
  echo "✓ ENGINE USES SHARED OWNER" ||
  echo "⚠ ENGINE OWNERSHIP INVALID"

[ "$ENGINE_RESET_REFS" -eq 0 ] &&
  echo "✓ ENGINE DOES NOT RESET SHARED OWNER" ||
  echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$RUNTIME_CREATIONS_TOTAL" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" ||
  echo "⚠ MULTIPLE RUNTIME CONSTRUCTION PATHS"

[ "$PROVIDER_GET_RUNTIME" -eq 1 ] &&
  [ "$PROVIDER_DIRECT_RUNTIME" -eq 0 ] &&
  echo "✓ PROVIDER SHARED OWNERSHIP PRESERVED" ||
  echo "⚠ PROVIDER OWNERSHIP REGRESSED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT INTEGRATION DETECTED"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "========================================"
  echo "✓ PATCH000.60 SUCCESS"
  echo
  echo "WORKSPACE RUNTIME  : SHARED"
  echo "PROVIDER OWNERSHIP : SHARED"
  echo "ENGINE OWNERSHIP   : SHARED ADAPTER"
  echo "OWNER RESET        : NOT ENGINE-OWNED"
  echo "ROOT INTEGRATION   : NOT STARTED"
  echo "========================================"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.60 FAILED"
  echo
  echo "Backup:"
  echo "$BACKUP/WorkspaceEngine.ts"
  echo "========================================"
  exit 1
fi

echo
echo "MODIFIED:"
echo "  WorkspaceEngine.ts"

echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceRuntimeOwner"
echo "  WorkspaceProvider"
echo "  PlatformRuntime"
echo "  PlatformBootstrap"
echo "  EngineLoader"
echo "  main.tsx"
echo "  legacy workspace scaffolds"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.61 — WORKSPACE ENGINE SHARED RUNTIME LIFECYCLE VERIFICATION"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.60 SELESAI"
echo "========================================"
