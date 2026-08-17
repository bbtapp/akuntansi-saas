#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.65 — WORKSPACE ACTIVE SELECTION CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00065"
rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
CONFIG="src/shared/workspace/config/workspaces.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-active-selection-contract.test.tsx"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  --pretty false \
  >"$LOG_DIR/ts-before.log" 2>&1

TS_BEFORE=$(
  grep -c "error TS" \
    "$LOG_DIR/ts-before.log" || true
)

DEV_HTTP=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard || true
)

echo "TypeScript errors : $TS_BEFORE"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] CURRENT SELECTION CONTRACT"

echo "===== WorkspaceProvider ====="
sed -n '1,240p' "$PROVIDER"

echo
echo "===== WorkspaceService ====="
sed -n '1,240p' "$SERVICE"

echo
echo "===== defaultWorkspaces ====="
cat "$CONFIG"

INITIAL_ID_REFS=$(
  grep -c "initialWorkspaceId" \
    "$PROVIDER" || true
)

SERVICE_SELECT_REFS=$(
  grep -c "service.select" \
    "$PROVIDER" || true
)

ACTIVE_NULL_REFS=$(
  grep -c "useState<Workspace | null>" \
    "$PROVIDER" || true
)

DEFAULT_ID_REFS=$(
  grep -c 'id: "default"' \
    "$CONFIG" || true
)

DEFAULT_ENABLED_REFS=$(
  grep -c 'enabled: true' \
    "$CONFIG" || true
)

echo
echo "initialWorkspaceId refs : $INITIAL_ID_REFS"
echo "Provider select refs    : $SERVICE_SELECT_REFS"
echo "Nullable active state   : $ACTIVE_NULL_REFS"
echo "Default workspace id    : $DEFAULT_ID_REFS"
echo "Default enabled         : $DEFAULT_ENABLED_REFS"

echo
echo "[3/9] SHARED RUNTIME OWNERSHIP"

OWNER_GET_RUNTIME=$(
  grep -c "getRuntime" \
    "$OWNER" || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c "getRuntime" \
    "$PROVIDER" || true
)

ENGINE_GET_RUNTIME=$(
  grep -c "getRuntime" \
    "$ENGINE" || true
)

OWNER_RESET_REFS=$(
  grep -c "workspaceRuntimeOwner.reset" \
    "$ENGINE" || true
)

echo "Owner getRuntime refs    : $OWNER_GET_RUNTIME"
echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs  : $OWNER_RESET_REFS"

echo
echo "[4/9] CREATE SELECTION CONTRACT HARNESS"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'TEST'
/* @vitest-environment jsdom */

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
  defaultWorkspaces,
} from "../config"

import {
  WorkspaceProvider,
} from "../providers"

import {
  workspaceRuntimeOwner,
} from "../runtime"

import {
  useWorkspace,
} from "../hooks"

import type {
  Workspace,
} from "../contracts"

function Probe() {
  const {
    workspaces,
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <div data-testid="count">
        {workspaces.length}
      </div>

      <div data-testid="active">
        {activeWorkspace?.id ?? "null"}
      </div>

      <button
        type="button"
        onClick={() =>
          selectWorkspace("secondary")
        }
      >
        select-secondary
      </button>
    </div>
  )
}

const workspaces:
  readonly Workspace[] = [
    {
      id: "default",
      name: "Default Workspace",
      enabled: true,
    },
    {
      id: "secondary",
      name: "Secondary Workspace",
      enabled: true,
    },
    {
      id: "disabled",
      name: "Disabled Workspace",
      enabled: false,
    },
  ]

describe(
  "Workspace active selection contract",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      cleanup()
      workspaceRuntimeOwner.reset()
    })

    it(
      "has no active workspace when no initial workspace is provided",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("null")
      },
    )

    it(
      "selects explicit initial workspace",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId="default"
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("default")
      },
    )

    it(
      "does not implicitly select default workspace",
      () => {
        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("count")
            .textContent,
        ).toBe(
          String(defaultWorkspaces.length),
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("null")
      },
    )

    it(
      "rejects unknown initial workspace",
      () => {
        expect(() =>
          render(
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="unknown"
            >
              <Probe />
            </WorkspaceProvider>,
          ),
        ).toThrow(
          "Workspace not found: unknown",
        )
      },
    )

    it(
      "rejects disabled initial workspace",
      () => {
        expect(() =>
          render(
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="disabled"
            >
              <Probe />
            </WorkspaceProvider>,
          ),
        ).toThrow(
          "Workspace disabled: disabled",
        )
      },
    )

    it(
      "supports explicit workspace selection",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("null")

        act(() => {
          screen
            .getByRole(
              "button",
              {
                name:
                  "select-secondary",
              },
            )
            .click()
        })

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("secondary")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("secondary")
      },
    )

    it(
      "preserves selected workspace in shared runtime across provider remount",
      () => {
        const first =
          render(
            <WorkspaceProvider
              workspaces={workspaces}
            >
              <Probe />
            </WorkspaceProvider>,
          )

        act(() => {
          screen
            .getByRole(
              "button",
              {
                name:
                  "select-secondary",
              },
            )
            .click()
        })

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("secondary")

        first.unmount()

        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("secondary")

        /*
         * Important:
         *
         * Provider local state currently starts
         * from initialWorkspaceId, not from
         * service.getActive().
         */
        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("null")
      },
    )

    it(
      "survives React StrictMode",
      () => {
        render(
          <StrictMode>
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="default"
            >
              <Probe />
            </WorkspaceProvider>
          </StrictMode>,
        )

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
  },
)
TEST

echo "✓ active selection harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list \
  "$TEST_FILE" \
  >"$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TESTS_DISCOVERED=$(
  grep -c \
    "Workspace active selection contract >" \
    "$LOG_DIR/list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[6/9] EXECUTE SELECTION CONTRACT TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/test.log"

TEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $TEST_EXIT"

echo
echo "[7/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

echo "✓ temporary harness removed"

echo
echo "[8/9] ENGINEERING + OWNERSHIP GATES"

npx tsc --noEmit \
  --pretty false \
  >"$LOG_DIR/ts-after.log" 2>&1

TS_AFTER=$(
  grep -c "error TS" \
    "$LOG_DIR/ts-after.log" || true
)

npm run build \
  >"$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

DEV_HTTP_FINAL=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard || true
)

RUNTIME_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src/shared/workspace \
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

MAIN_WORKSPACE_REFS=$(
  grep -c "WorkspaceProvider" \
    src/main.tsx || true
)

echo "TypeScript errors         : $TS_AFTER"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_FINAL"
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "main WorkspaceProvider refs: $MAIN_WORKSPACE_REFS"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.65 RESULT"
echo "========================================"
echo "Pre TypeScript errors     : $TS_BEFORE"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_AFTER"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_FINAL"
echo
echo "initialWorkspaceId refs   : $INITIAL_ID_REFS"
echo "Provider select refs      : $SERVICE_SELECT_REFS"
echo "Nullable active state     : $ACTIVE_NULL_REFS"
echo "Default workspace id      : $DEFAULT_ID_REFS"
echo "Default enabled           : $DEFAULT_ENABLED_REFS"
echo
echo "Owner getRuntime refs     : $OWNER_GET_RUNTIME"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs   : $OWNER_RESET_REFS"
echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "main WorkspaceProvider refs: $MAIN_WORKSPACE_REFS"
echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$TESTS_DISCOVERED" -eq 8 ]; then
  echo "✓ 8 SELECTION TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 8 SELECTION TESTS"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ CURRENT SELECTION CONTRACT VERIFIED"
else
  echo "⚠ SELECTION CONTRACT TESTS FAILED"
fi

if [ "$TS_AFTER" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT DIRTY"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP_FINAL" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP_FINAL"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION CONTRACT CHANGED"
fi

echo
echo "CURRENT SEMANTICS UNDER REVIEW:"
echo
echo "  no initialWorkspaceId"
echo "      -> Provider activeWorkspace = null"
echo
echo "  explicit valid initialWorkspaceId"
echo "      -> selected"
echo
echo "  unknown initialWorkspaceId"
echo "      -> rejected"
echo
echo "  disabled initialWorkspaceId"
echo "      -> rejected"
echo
echo "  explicit selectWorkspace(id)"
echo "      -> Provider + shared service updated"
echo
echo "  Provider remount"
echo "      -> shared runtime retains selection"
echo "      -> Provider local active state currently resets"
echo
echo "DECISION REQUIRED AFTER THIS PATCH:"
echo
echo "  A. Preserve nullable active workspace"
echo "  B. Automatically select default workspace"
echo "  C. Hydrate Provider state from shared runtime"
echo "  D. Define precedence:"
echo "       initialWorkspaceId"
echo "       vs existing runtime selection"
echo "       vs default workspace"
echo
echo "NO PRODUCTION SOURCE MODIFIED."
echo "NO PROVIDER SEMANTICS MODIFIED."
echo "NO SERVICE SEMANTICS MODIFIED."
echo "NO ENGINE SEMANTICS MODIFIED."
echo "NO ROOT COMPOSITION MODIFIED."
echo
echo "NEXT AFTER REVIEW:"
echo "PATCH000.66 — WORKSPACE ACTIVE SELECTION SEMANTICS"
echo
echo "Logs:"
echo "$LOG_DIR"
echo "========================================"
echo " PATCH000.65 SELESAI"
echo "========================================"
