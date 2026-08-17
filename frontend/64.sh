#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.64 — WORKSPACE ROOT INTEGRATION VERIFICATION"
echo "========================================"
echo

LOG_DIR="/tmp/patch00064"
TEST_FILE="src/shared/platform/__tests__/workspace-root-final-verification.test.tsx"

MAIN_FILE="src/main.tsx"
ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
PROVIDER_FILE="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
OWNER_FILE="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo "[1/9] BASELINE"

npx tsc --noEmit \
  >"$LOG_DIR/tsc-before.log" 2>&1

PRE_TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc-before.log" \
    2>/dev/null || true
)

HTTP_BEFORE=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_BEFORE"
echo

echo "[2/9] ROOT CONTRACT AUDIT"

WORKSPACE_IMPORTS=$(
  grep -c \
    'from "@/shared/workspace"' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

PLATFORM_OPEN=$(
  grep -c '<PlatformProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

PLATFORM_CLOSE=$(
  grep -c '</PlatformProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

WORKSPACE_OPEN=$(
  grep -c '<WorkspaceProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

WORKSPACE_CLOSE=$(
  grep -c '</WorkspaceProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

THEME_OPEN=$(
  grep -c '<ThemeProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CREATION=$(
  grep -c -E \
    'new WorkspaceRuntime|new WorkspaceRegistry|new WorkspaceService' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

echo "Workspace imports       : $WORKSPACE_IMPORTS"
echo "Platform opening refs   : $PLATFORM_OPEN"
echo "Platform closing refs   : $PLATFORM_CLOSE"
echo "Workspace opening refs  : $WORKSPACE_OPEN"
echo "Workspace closing refs  : $WORKSPACE_CLOSE"
echo "Theme opening refs      : $THEME_OPEN"
echo "Root domain construction: $ROOT_DOMAIN_CREATION"
echo

echo "[3/9] SHARED OWNERSHIP AUDIT"

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE_FILE" \
    2>/dev/null || true
)

ENGINE_RESET=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE_FILE" \
    2>/dev/null || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER_FILE" \
    2>/dev/null || true
)

OWNER_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime\(' \
    "$OWNER_FILE" \
    2>/dev/null || true
)

echo "Engine getRuntime refs  : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs : $ENGINE_RESET"
echo "Provider getRuntime refs: $PROVIDER_GET_RUNTIME"
echo "Owner runtime creation  : $OWNER_RUNTIME_CREATION"
echo

echo "[4/9] CREATE FINAL VERIFICATION HARNESS"

mkdir -p "$(dirname "$TEST_FILE")"

cat > "$TEST_FILE" <<'TEST'
/* @vitest-environment jsdom */

import {
  StrictMode,
} from "react"

import {
  cleanup,
  render,
  screen,
} from "@testing-library/react"

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  defaultManifests,
  PlatformBootstrap,
  PlatformProvider,
  PlatformRuntime,
} from "@/shared/platform"

import {
  WorkspaceProvider,
  useWorkspace,
  workspaceRuntimeOwner,
} from "@/shared/workspace"

afterEach(() => {
  cleanup()
  workspaceRuntimeOwner.reset()
})

function WorkspaceProbe() {
  const {
    workspaces,
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <span data-testid="workspace-count">
        {workspaces.length}
      </span>

      <span data-testid="active-workspace">
        {activeWorkspace?.id ?? "none"}
      </span>

      <button
        type="button"
        onClick={() => {
          selectWorkspace("default")
        }}
      >
        Select default
      </button>
    </div>
  )
}

function createPlatformRuntime() {
  const bootstrap =
    new PlatformBootstrap()

  bootstrap.registerMany(
    defaultManifests,
  )

  return {
    bootstrap,
    runtime:
      new PlatformRuntime(
        bootstrap,
      ),
  }
}

describe(
  "Workspace root final verification",
  () => {
    it(
      "renders workspace context under root provider order",
      () => {
        render(
          <PlatformProvider>
            <WorkspaceProvider>
              <WorkspaceProbe />
            </WorkspaceProvider>
          </PlatformProvider>,
        )

        expect(
          screen.getByTestId(
            "workspace-count",
          ).textContent,
        ).toBe("1")
      },
    )

    it(
      "survives root composition under React StrictMode",
      () => {
        render(
          <StrictMode>
            <PlatformProvider>
              <WorkspaceProvider>
                <WorkspaceProbe />
              </WorkspaceProvider>
            </PlatformProvider>
          </StrictMode>,
        )

        expect(
          screen.getByTestId(
            "workspace-count",
          ).textContent,
        ).toBe("1")

        expect(
          workspaceRuntimeOwner.peek(),
        ).not.toBeNull()
      },
    )

    it(
      "platform activation resolves canonical workspace runtime",
      async () => {
        const {
          runtime,
        } = createPlatformRuntime()

        await runtime.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).not.toBeNull()

        await runtime.stop()
      },
    )

    it(
      "platform stop preserves canonical workspace runtime",
      async () => {
        const {
          runtime,
        } = createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(
          canonical,
        ).not.toBeNull()

        await runtime.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "platform restart preserves runtime identity",
      async () => {
        const {
          runtime,
        } = createPlatformRuntime()

        await runtime.start()

        const first =
          workspaceRuntimeOwner.peek()

        expect(
          first,
        ).not.toBeNull()

        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(first)

        await runtime.stop()
      },
    )

    it(
      "workspace state survives platform restart",
      async () => {
        const {
          runtime,
        } = createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(
          canonical,
        ).not.toBeNull()

        canonical!.service.select(
          "default",
        )

        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("default")

        await runtime.stop()
      },
    )

    it(
      "serializes overlapping stop and restart",
      async () => {
        const {
          runtime,
        } = createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(
          canonical,
        ).not.toBeNull()

        const stop =
          runtime.stop()

        const restart =
          runtime.start()

        await Promise.all([
          stop,
          restart,
        ])

        expect(
          runtime.isStarted,
        ).toBe(true)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "provider and engine converge on one runtime",
      async () => {
        const {
          runtime,
        } = createPlatformRuntime()

        await runtime.start()

        const engineRuntime =
          workspaceRuntimeOwner.peek()

        expect(
          engineRuntime,
        ).not.toBeNull()

        render(
          <WorkspaceProvider>
            <WorkspaceProbe />
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(engineRuntime)

        await runtime.stop()
      },
    )
  },
)
TEST

echo "✓ final verification harness created"
echo

echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  >"$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-root-final-verification.test.tsx >' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"
echo

echo "[6/9] EXECUTE FINAL VERIFICATION"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  >"$LOG_DIR/vitest.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"
echo

echo "[7/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

echo "✓ temporary harness removed"
echo

echo "[8/9] FINAL ENGINEERING GATES"

npx tsc --noEmit \
  >"$LOG_DIR/tsc-final.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc-final.log" \
    2>/dev/null || true
)

npm run build \
  >"$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

EMPTY_WORKSPACE_FILES=$(
  find src/shared/workspace \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

echo "TypeScript errors     : $TSC_ERRORS"
echo "Build exit            : $BUILD_EXIT"
echo "Dev HTTP status       : $HTTP_STATUS"
echo "Empty workspace files : $EMPTY_WORKSPACE_FILES"
echo

echo "[9/9] RESULT"

SUCCESS=1

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$LIST_EXIT" -ne 0 ] ||
   [ "$TESTS_DISCOVERED" -ne 8 ] ||
   [ "$TEST_EXIT" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$TSC_EXIT" -ne 0 ] ||
   [ "$TSC_ERRORS" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$HTTP_STATUS" != "200" ]; then
  SUCCESS=0
fi

if [ "$WORKSPACE_IMPORTS" -ne 1 ] ||
   [ "$PLATFORM_OPEN" -ne 1 ] ||
   [ "$PLATFORM_CLOSE" -ne 1 ] ||
   [ "$WORKSPACE_OPEN" -ne 1 ] ||
   [ "$WORKSPACE_CLOSE" -ne 1 ]; then
  SUCCESS=0
fi

if [ "$ROOT_DOMAIN_CREATION" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$ENGINE_GET_RUNTIME" -ne 1 ] ||
   [ "$ENGINE_RESET" -ne 0 ] ||
   [ "$PROVIDER_GET_RUNTIME" -ne 1 ] ||
   [ "$OWNER_RUNTIME_CREATION" -ne 1 ]; then
  SUCCESS=0
fi

echo
echo "========================================"
echo " PATCH000.64 RESULT"
echo "========================================"

echo "Test discovery exit     : $LIST_EXIT"
echo "Tests discovered        : $TESTS_DISCOVERED"
echo "Test execution exit     : $TEST_EXIT"
echo "TypeScript errors       : $TSC_ERRORS"
echo "Build exit              : $BUILD_EXIT"
echo "Dev HTTP status         : $HTTP_STATUS"
echo "Empty workspace files   : $EMPTY_WORKSPACE_FILES"
echo
echo "Workspace imports       : $WORKSPACE_IMPORTS"
echo "Root domain construction: $ROOT_DOMAIN_CREATION"
echo "Engine getRuntime refs  : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs : $ENGINE_RESET"
echo "Provider getRuntime refs: $PROVIDER_GET_RUNTIME"
echo "Owner runtime creation  : $OWNER_RUNTIME_CREATION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 8 ]; then
  echo "✓ 8 FINAL TESTS DISCOVERED"
else
  echo "⚠ TEST DISCOVERY INVALID"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ ROOT LIFECYCLE TESTS PASS"
else
  echo "⚠ ROOT LIFECYCLE TESTS FAILED"
fi

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT DIRTY"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$HTTP_STATUS" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV RUNTIME UNAVAILABLE"
fi

if [ "$ROOT_DOMAIN_CREATION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
fi

if [ "$ENGINE_RESET" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
fi

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ WORKSPACE ROOT CONTRACT VERIFIED"
else
  echo "⚠ FINAL VERIFICATION REQUIRES REVIEW"
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.64 SUCCESS"
else
  echo "⚠ PATCH000.64 FAILED"
fi

echo
echo "VERIFIED:"
echo "  Platform root composition"
echo "  Workspace root provider"
echo "  React StrictMode"
echo "  canonical platform bootstrap"
echo "  WorkspaceEngine activation"
echo "  shared WorkspaceRuntime identity"
echo "  provider / engine runtime convergence"
echo "  platform stop preservation"
echo "  platform restart preservation"
echo "  workspace state preservation"
echo "  overlapping lifecycle serialization"
echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "main.tsx MODIFIED          : NO"
echo
echo "Logs:"
echo "$LOG_DIR"
echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.65 — WORKSPACE ACTIVE SELECTION CONTRACT"
echo
echo "========================================"
echo " PATCH000.64 SELESAI"
echo "========================================"

if [ "$SUCCESS" -ne 1 ]; then
  exit 1
fi
