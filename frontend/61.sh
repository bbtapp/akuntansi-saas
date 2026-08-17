#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.61 — WORKSPACE SHARED RUNTIME LIFECYCLE VERIFICATION"
echo "========================================"

OUT="/tmp/patch00061"

ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
MAIN="src/main.tsx"

TEST_DIR="src/shared/platform/__tests__"
TEST_FILE="$TEST_DIR/workspace-shared-runtime-lifecycle.test.ts"

rm -rf "$OUT"
mkdir -p "$OUT"
mkdir -p "$TEST_DIR"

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
  cat "$OUT/tsc-before.log"
  exit 1
fi

echo
echo "[2/9] OWNERSHIP CONTRACT AUDIT"

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" || true
)

ENGINE_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" || true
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

echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime  : $PROVIDER_DIRECT_RUNTIME"
echo "Owner runtime creation   : $OWNER_RUNTIME_CREATION"

echo
echo "[3/9] CREATE LIFECYCLE HARNESS"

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

import {
  PlatformBootstrap,
} from "../bootstrap"

import {
  PlatformRuntime,
} from "../runtime"

describe(
  "Workspace shared runtime lifecycle",
  () => {
    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "engine resolves canonical owner runtime",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        const engine =
          new WorkspaceEngine()

        engine.initialize()

        expect(
          engine.workspaceRuntime,
        ).toBe(canonical)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "engine dispose preserves canonical runtime",
      () => {
        const engine =
          new WorkspaceEngine()

        engine.initialize()

        const canonical =
          workspaceRuntimeOwner.peek()

        engine.dispose()

        expect(
          engine.workspaceRuntime,
        ).toBeNull()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "engine restart resolves same runtime",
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
          workspaceRuntimeOwner.peek(),
        ).toBe(first)
      },
    )

    it(
      "shared runtime preserves selected workspace across engine restart",
      () => {
        const runtime =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        runtime.service.select(
          "default",
        )

        const engine =
          new WorkspaceEngine()

        engine.initialize()
        engine.dispose()
        engine.initialize()

        expect(
          engine.workspaceRuntime,
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("default")
      },
    )

    it(
      "platform start exposes same workspace runtime",
      async () => {
        const bootstrap =
          new PlatformBootstrap()

        const runtime =
          new PlatformRuntime(
            bootstrap,
          )

        await runtime.start()

        const workspaceEngine =
          bootstrap.registry.get(
            "workspace",
          )

        expect(
          workspaceEngine,
        ).toBeDefined()

        expect(
          workspaceRuntimeOwner.peek(),
        ).not.toBeNull()

        await runtime.stop()
      },
    )

    it(
      "platform stop preserves shared workspace runtime",
      async () => {
        const runtime =
          new PlatformRuntime(
            new PlatformBootstrap(),
          )

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        await runtime.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "platform start stop start preserves canonical workspace runtime",
      async () => {
        const runtime =
          new PlatformRuntime(
            new PlatformBootstrap(),
          )

        await runtime.start()

        const first =
          workspaceRuntimeOwner.peek()

        expect(first).not.toBeNull()

        await runtime.stop()
        await runtime.start()

        const second =
          workspaceRuntimeOwner.peek()

        expect(second).toBe(first)

        await runtime.stop()
      },
    )

    it(
      "overlapping platform stop and restart preserves runtime identity",
      async () => {
        const runtime =
          new PlatformRuntime(
            new PlatformBootstrap(),
          )

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        const stop =
          runtime.stop()

        const restart =
          runtime.start()

        await Promise.all([
          stop,
          restart,
        ])

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          runtime.isStarted,
        ).toBe(true)

        await runtime.stop()
      },
    )
  },
)
TS

echo "✓ temporary lifecycle harness created"

echo
echo "[4/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1

LIST_EXIT=$?

cat "$OUT/list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-shared-runtime-lifecycle.test.ts' \
    "$OUT/list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[5/9] EXECUTE LIFECYCLE TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$OUT/test.log" 2>&1

TEST_EXIT=$?

cat "$OUT/test.log"

echo
echo "Vitest exit : $TEST_EXIT"

echo
echo "[6/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

echo "✓ temporary lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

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
  cat "$OUT/tsc.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$OUT/build.log"
fi

echo
echo "[8/9] FINAL OWNERSHIP + RUNTIME GATES"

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

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    "$MAIN" \
    2>/dev/null || true
)

echo "Dev HTTP status          : $HTTP_STATUS"
echo "Runtime creations total  : $RUNTIME_CREATIONS_TOTAL"
echo "Registry creations total : $REGISTRY_CREATIONS_TOTAL"
echo "Service creations total  : $SERVICE_CREATIONS_TOTAL"
echo "main.tsx workspace refs  : $MAIN_WORKSPACE_REFS"

echo
echo "[9/9] RESULT"

SUCCESS=1

if \
  [ "$LIST_EXIT" -ne 0 ] || \
  [ "$TESTS_DISCOVERED" -ne 8 ] || \
  [ "$TEST_EXIT" -ne 0 ] || \
  [ "$TSC_ERRORS" -ne 0 ] || \
  [ "$BUILD_EXIT" -ne 0 ] || \
  [ "$HTTP_STATUS" != "200" ] || \
  [ "$ENGINE_GET_RUNTIME" -ne 1 ] || \
  [ "$ENGINE_RESET_REFS" -ne 0 ] || \
  [ "$PROVIDER_GET_RUNTIME" -ne 1 ] || \
  [ "$PROVIDER_DIRECT_RUNTIME" -ne 0 ] || \
  [ "$OWNER_RUNTIME_CREATION" -ne 1 ] || \
  [ "$RUNTIME_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$REGISTRY_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$SERVICE_CREATIONS_TOTAL" -ne 1 ] || \
  [ "$MAIN_WORKSPACE_REFS" -ne 0 ]
then
  SUCCESS=0
fi

echo
echo "========================================"
echo " PATCH000.61 RESULT"
echo "========================================"

echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $TESTS_DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TSC_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $HTTP_STATUS"
echo
echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime  : $PROVIDER_DIRECT_RUNTIME"
echo "Owner runtime creation   : $OWNER_RUNTIME_CREATION"
echo
echo "Runtime creations total  : $RUNTIME_CREATIONS_TOTAL"
echo "Registry creations total : $REGISTRY_CREATIONS_TOTAL"
echo "Service creations total  : $SERVICE_CREATIONS_TOTAL"
echo "main.tsx workspace refs  : $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  [ "$TESTS_DISCOVERED" -eq 8 ] &&
  echo "✓ 8 LIFECYCLE TESTS DISCOVERED" ||
  echo "⚠ TEST DISCOVERY INVALID"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ SHARED RUNTIME LIFECYCLE TESTS PASS" ||
  echo "⚠ LIFECYCLE TESTS FAILED"

[ "$ENGINE_RESET_REFS" -eq 0 ] &&
  echo "✓ ENGINE DOES NOT DESTROY SHARED OWNER" ||
  echo "⚠ ENGINE DESTROYS SHARED OWNER"

[ "$RUNTIME_CREATIONS_TOTAL" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" ||
  echo "⚠ RUNTIME CONSTRUCTION REGRESSED"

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
  echo "✓ ROOT INTEGRATION STILL NOT STARTED" ||
  echo "⚠ ROOT WORKSPACE INTEGRATION DETECTED"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "========================================"
  echo "✓ PATCH000.61 SUCCESS"
  echo
  echo "ENGINE ADAPTER      : VERIFIED"
  echo "SHARED RUNTIME      : STABLE"
  echo "ENGINE RESTART      : VERIFIED"
  echo "PLATFORM RESTART    : VERIFIED"
  echo "OVERLAP SERIALIZE   : VERIFIED"
  echo "OWNER DESTRUCTION   : NOT ENGINE-OWNED"
  echo "ROOT INTEGRATION    : NOT STARTED"
  echo "========================================"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.61 FAILED"
  echo
  echo "NO PRODUCTION REPAIR SHOULD BE MADE"
  echo "UNTIL THE FAILED CONTRACT IS DIAGNOSED."
  echo "========================================"
  exit 1
fi

echo
echo "VERIFIED LIFECYCLE:"
echo
echo "WorkspaceProvider / consumer"
echo "          │"
echo "          ▼"
echo " workspaceRuntimeOwner"
echo "          │"
echo "          ▼"
echo "   WorkspaceRuntime"
echo "          ▲"
echo "          │"
echo "   WorkspaceEngine"
echo
echo "Engine dispose:"
echo "  releases engine reference only"
echo "  shared owner/runtime survives"
echo
echo "Platform restart:"
echo "  stop -> start"
echo "  resolves same canonical runtime"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.62 — WORKSPACE ROOT INTEGRATION READINESS"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.61 SELESAI"
echo "========================================"
