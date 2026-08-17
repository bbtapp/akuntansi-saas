#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.67 — WORKSPACE ACTIVE SELECTION LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00067"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-active-selection-lifecycle.test.tsx"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
MAIN="src/main.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/pre-tsc.log" 2>&1 || true

PRE_TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/pre-tsc.log" || true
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
echo "[2/9] SELECTION CONTRACT AUDIT"

GET_ACTIVE_REFS=$(
  grep -c 'service\.getActive' \
    "$PROVIDER" 2>/dev/null || true
)

PROVIDER_SELECT_REFS=$(
  grep -c 'service\.select' \
    "$PROVIDER" 2>/dev/null || true
)

SERVICE_ACTIVE_REFS=$(
  grep -c 'activeWorkspaceId' \
    "$SERVICE" 2>/dev/null || true
)

OWNER_GET_RUNTIME_REFS=$(
  grep -c 'getRuntime' \
    "$OWNER" 2>/dev/null || true
)

ENGINE_GET_RUNTIME_REFS=$(
  grep -c 'workspaceRuntimeOwner\.getRuntime' \
    "$ENGINE" 2>/dev/null || true
)

ENGINE_RESET_REFS=$(
  grep -c 'workspaceRuntimeOwner\.reset' \
    "$ENGINE" 2>/dev/null || true
)

echo "Provider getActive refs : $GET_ACTIVE_REFS"
echo "Provider select refs    : $PROVIDER_SELECT_REFS"
echo "Service active refs     : $SERVICE_ACTIVE_REFS"
echo "Owner getRuntime refs   : $OWNER_GET_RUNTIME_REFS"
echo "Engine getRuntime refs  : $ENGINE_GET_RUNTIME_REFS"
echo "Engine owner reset refs : $ENGINE_RESET_REFS"

echo
echo "[3/9] CREATE LIFECYCLE HARNESS"

cat > "$TEST_FILE" <<'TEST'
import {
  StrictMode,
} from "react"

import {
  act,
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

describe(
  "Workspace active selection lifecycle",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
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
          screen
            .getByRole(
              "button",
              {
                name:
                  "select-default",
              },
            )
            .click()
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
          screen
            .getByRole(
              "button",
              {
                name:
                  "select-default",
              },
            )
            .click()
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
        const platform =
          createPlatformRuntime()

        await platform.start()

        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        act(() => {
          screen
            .getByRole(
              "button",
              {
                name:
                  "select-default",
              },
            )
            .click()
        })

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        await platform.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime?.service
            .getActive()
            ?.id,
        ).toBe("default")

        await platform.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime?.service
            .getActive()
            ?.id,
        ).toBe("default")

        await platform.stop()
      },
    )

    it(
      "hydrates provider after platform restart",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const first =
          render(
            <WorkspaceProvider>
              <Probe />
            </WorkspaceProvider>,
          )

        act(() => {
          screen
            .getByRole(
              "button",
              {
                name:
                  "select-default",
              },
            )
            .click()
        })

        first.unmount()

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

        await platform.stop()
      },
    )

    it(
      "explicit initial workspace overrides existing runtime selection",
      () => {
        const runtime =
          workspaceRuntimeOwner.getRuntime([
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
          ])

        runtime.service.select(
          "first",
        )

        render(
          <WorkspaceProvider
            workspaces={[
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
            ]}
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
        const platform =
          createPlatformRuntime()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        runtime?.service.select(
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
          runtime?.service
            .getActive()
            ?.id,
        ).toBe("default")

        await platform.stop()
      },
    )
  },
)
TEST

echo "✓ lifecycle harness created"

echo
echo "[4/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'Workspace active selection lifecycle >' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[5/9] EXECUTE LIFECYCLE TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"

echo
echo "[6/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

if [ ! -f "$TEST_FILE" ]; then
  echo "✓ temporary lifecycle harness removed"
else
  echo "⚠ temporary lifecycle harness remains"
fi

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1 || true

TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    --max-time 5 \
    http://127.0.0.1:5173/ \
    2>/dev/null || true
)

DEV_HTTP="${DEV_HTTP:-000}"

RUNTIME_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l
)

REGISTRY_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l
)

SERVICE_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c -E \
    'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$MAIN" 2>/dev/null || true
)

ENGINE_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner\.reset' \
    "$ENGINE" 2>/dev/null || true
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.67 RESULT"
echo "========================================"

echo "Pre TypeScript errors    : $PRE_TS_ERRORS"
echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $TESTS_DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TS_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $DEV_HTTP"

echo
echo "Provider getActive refs  : $GET_ACTIVE_REFS"
echo "Provider select refs     : $PROVIDER_SELECT_REFS"
echo "Service active refs      : $SERVICE_ACTIVE_REFS"
echo "Owner getRuntime refs    : $OWNER_GET_RUNTIME_REFS"
echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME_REFS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"

echo
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 8 ]; then
  echo "✓ 8 LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ TEST DISCOVERY CONTRACT FAILED"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ ACTIVE SELECTION LIFECYCLE TESTS PASS"
else
  echo "⚠ ACTIVE SELECTION LIFECYCLE TESTS FAILED"
fi

if [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT DIRTY"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION CONTRACT CHANGED"
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT OWNS DOMAIN OBJECTS"
fi

echo
echo "VERIFIED LIFECYCLE:"
echo
echo "  null selection"
echo "       ↓"
echo "  explicit selection"
echo "       ↓"
echo "  shared WorkspaceService"
echo "       ↓"
echo "  Provider unmount"
echo "       ↓"
echo "  Provider remount"
echo "       ↓"
echo "  selection hydration"
echo "       ↓"
echo "  Platform stop/start"
echo "       ↓"
echo "  same runtime + same selection"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$LOG_DIR"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 8 ] &&
   [ "$TEST_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ] &&
   [ "$BUILD_EXIT" -eq 0 ] &&
   [ "$DEV_HTTP" = "200" ] &&
   [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ] &&
   [ "$ENGINE_RESET_REFS" -eq 0 ] &&
   [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then

  echo
  echo "========================================"
  echo "✓ PATCH000.67 SUCCESS"
  echo
  echo "ACTIVE SELECTION : LIFECYCLE VERIFIED"
  echo "RUNTIME STATE    : PRESERVED"
  echo "PROVIDER HYDRATE : VERIFIED"
  echo "PLATFORM RESTART : VERIFIED"
  echo "STRICTMODE       : VERIFIED"
  echo "========================================"
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH000.68 — WORKSPACE CONFIGURATION IDENTITY CONTRACT"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.67 FAILED"
  echo
  echo "DO NOT MODIFY PRODUCTION SOURCE."
  echo "DIAGNOSE THE FAILED CONTRACT FIRST."
  echo "========================================"
fi

echo
echo "========================================"
echo " PATCH000.67 SELESAI"
echo "========================================"
