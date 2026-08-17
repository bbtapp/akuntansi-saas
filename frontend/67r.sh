#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.67R — LIFECYCLE HARNESS REPAIR"
echo "========================================"

LOG_DIR="/tmp/patch00067r"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-active-selection-lifecycle-repair.test.tsx"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
MAIN="src/main.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$TEST_DIR"

echo
echo "[1/8] BASELINE"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/pre-tsc.log" 2>&1 || true

PRE_TS_ERRORS=$(
  grep -c "error TS" "$LOG_DIR/pre-tsc.log" || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    --max-time 5 \
    http://127.0.0.1:5173/ \
    2>/dev/null || true
)

DEV_HTTP="${DEV_HTTP:-000}"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/8] DIAGNOSE FAILED HARNESS"

echo "Previous failure classes:"
echo "  React tests  : document is not defined"
echo "  Platform test: runtime owner not resolved"
echo
echo "Repair:"
echo "  DOM environment       = jsdom"
echo "  Platform activation   = canonical bootstrap"
echo "  Production source     = untouched"

echo
echo "[3/8] CREATE REPAIRED HARNESS"

cat > "$TEST_FILE" <<'TEST'
// @vitest-environment jsdom

import {
  StrictMode,
} from "react"

import {
  act,
  cleanup,
  render,
  screen,
} from "@testing-library/react"

import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  WorkspaceProvider,
  useWorkspace,
  workspaceRuntimeOwner,
} from "@/shared/workspace"

import {
  defaultManifests,
  PlatformBootstrap,
} from "@/shared/platform/bootstrap"

import {
  PlatformRuntime,
} from "@/shared/platform/runtime"

function Probe() {
  const {
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <span data-testid="active">
        {activeWorkspace?.id ?? "null"}
      </span>

      <button
        type="button"
        onClick={() => {
          selectWorkspace("default")
        }}
      >
        select-default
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

  return new PlatformRuntime(
    bootstrap,
  )
}

async function startCanonicalPlatform() {
  const platform =
    createPlatformRuntime()

  await platform.start()

  const runtime =
    workspaceRuntimeOwner.peek()

  expect(runtime).not.toBeNull()

  return {
    platform,
    runtime: runtime!,
  }
}

describe(
  "Workspace active selection lifecycle repaired",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      cleanup()
      workspaceRuntimeOwner.reset()
    })

    it(
      "starts with null when no selection exists",
      () => {
        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("null")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive(),
        ).toBeNull()
      },
    )

    it(
      "updates provider and shared service together",
      () => {
        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        act(() => {
          screen.getByRole(
            "button",
            {
              name: "select-default",
            },
          ).click()
        })

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("default")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("default")
      },
    )

    it(
      "hydrates selection after provider remount",
      () => {
        const first =
          render(
            <WorkspaceProvider>
              <Probe />
            </WorkspaceProvider>,
          )

        act(() => {
          screen.getByRole(
            "button",
            {
              name: "select-default",
            },
          ).click()
        })

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        first.unmount()

        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("default")
      },
    )

    it(
      "preserves selection across platform stop and restart",
      async () => {
        const {
          platform,
          runtime,
        } =
          await startCanonicalPlatform()

        runtime.service.select(
          "default",
        )

        await platform.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("default")

        await platform.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("default")

        await platform.stop()
      },
    )

    it(
      "hydrates provider after platform restart",
      async () => {
        const {
          platform,
          runtime,
        } =
          await startCanonicalPlatform()

        runtime.service.select(
          "default",
        )

        await platform.stop()
        await platform.start()

        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("default")

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        await platform.stop()
      },
    )

    it(
      "explicit initial workspace overrides existing runtime selection",
      () => {
        const workspaces = [
          {
            id: "first",
            name: "First",
            enabled: true,
          },
          {
            id: "second",
            name: "Second",
            enabled: true,
          },
        ] as const

        const runtime =
          workspaceRuntimeOwner
            .getRuntime(workspaces)

        runtime.service.select(
          "first",
        )

        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId="second"
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("second")

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("second")
      },
    )

    it(
      "survives React StrictMode without losing selection",
      () => {
        const runtime =
          workspaceRuntimeOwner.getRuntime([
            {
              id: "default",
              name: "Default Workspace",
              enabled: true,
            },
          ])

        runtime.service.select(
          "default",
        )

        render(
          <StrictMode>
            <WorkspaceProvider>
              <Probe />
            </WorkspaceProvider>
          </StrictMode>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("default")

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("default")
      },
    )

    it(
      "preserves selection through overlapping platform stop and restart",
      async () => {
        const {
          platform,
          runtime,
        } =
          await startCanonicalPlatform()

        runtime.service.select(
          "default",
        )

        const stop =
          platform.stop()

        const restart =
          platform.start()

        await Promise.all([
          stop,
          restart,
        ])

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("default")

        await platform.stop()
      },
    )
  },
)
TEST

echo "✓ repaired lifecycle harness created"

echo
echo "[4/8] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'Workspace active selection lifecycle repaired >' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[5/8] EXECUTE REPAIRED TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"

echo
echo "[6/8] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

[ ! -f "$TEST_FILE" ] &&
  echo "✓ temporary harness removed"

echo
echo "[7/8] ENGINEERING GATES"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1 || true

TS_ERRORS=$(
  grep -c "error TS" "$LOG_DIR/tsc.log" || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    --max-time 5 \
    http://127.0.0.1:5173/ \
    2>/dev/null || true
)

DEV_HTTP="${DEV_HTTP:-000}"

ENGINE_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner\.reset' \
    "$ENGINE" 2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c -E \
    'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$MAIN" 2>/dev/null || true
)

RUNTIME_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l
)

echo "TypeScript errors        : $TS_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"
echo "Runtime creations total   : $RUNTIME_CREATIONS"

echo
echo "[8/8] RESULT"
echo
echo "========================================"
echo " PATCH000.67R RESULT"
echo "========================================"

echo "Pre TypeScript errors    : $PRE_TS_ERRORS"
echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $TESTS_DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TS_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $DEV_HTTP"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"
echo "Runtime creations total  : $RUNTIME_CREATIONS"

echo
echo "----------------------------------------"

if [ "$TESTS_DISCOVERED" -eq 8 ]; then
  echo "✓ 8 REPAIRED TESTS DISCOVERED"
else
  echo "⚠ TEST DISCOVERY CONTRACT FAILED"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ ACTIVE SELECTION LIFECYCLE VERIFIED"
else
  echo "⚠ LIFECYCLE CONTRACT STILL FAILING"
fi

[ "$TS_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN"

[ "$DEV_HTTP" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY"

[ "$ENGINE_RESET_REFS" -eq 0 ] &&
  echo "✓ ENGINE PRESERVES SHARED OWNER"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] &&
  echo "✓ ROOT OWNERSHIP CLEAN"

[ "$RUNTIME_CREATIONS" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 8 ] &&
   [ "$TEST_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ] &&
   [ "$BUILD_EXIT" -eq 0 ] &&
   [ "$DEV_HTTP" = "200" ] &&
   [ "$ENGINE_RESET_REFS" -eq 0 ] &&
   [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] &&
   [ "$RUNTIME_CREATIONS" -eq 1 ]; then

  echo
  echo "========================================"
  echo "✓ PATCH000.67R SUCCESS"
  echo
  echo "ACTIVE SELECTION : LIFECYCLE VERIFIED"
  echo "PROVIDER HYDRATE : VERIFIED"
  echo "PLATFORM RESTART : VERIFIED"
  echo "RUNTIME IDENTITY : PRESERVED"
  echo "STRICTMODE       : VERIFIED"
  echo "========================================"

  echo
  echo "NEXT:"
  echo "PATCH000.68 — WORKSPACE CONFIGURATION IDENTITY CONTRACT"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.67R FAILED"
  echo
  echo "NO PRODUCTION REPAIR."
  echo "DIAGNOSE THE REMAINING CONTRACT."
  echo "========================================"
fi

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$LOG_DIR"

echo
echo "========================================"
echo " PATCH000.67R SELESAI"
echo "========================================"
