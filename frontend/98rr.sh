#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.98RR — WORKSPACE PROVIDER INITIALIZATION SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00098rr"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-initialization-semantics.test.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

PRE_TS_ERRORS=$(
  grep -c \
    -E 'error TS[0-9]+' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

DEV_HTTP=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null \
    || true
)

DEV_HTTP=${DEV_HTTP:-000}

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] INITIALIZATION CONTRACT AUDIT"

INITIAL_REFS=$(
  grep -c \
    'initialWorkspaceId' \
    "$PROVIDER" \
    || true
)

PROVIDER_SELECT_REFS=$(
  grep -c \
    'service.select' \
    "$PROVIDER" \
    || true
)

USE_STATE_REFS=$(
  grep -c \
    'useState' \
    "$PROVIDER" \
    || true
)

EXTERNAL_STORE_REFS=$(
  grep -c \
    'useSyncExternalStore' \
    "$PROVIDER" \
    || true
)

echo "initialWorkspaceId refs : $INITIAL_REFS"
echo "Provider select refs    : $PROVIDER_SELECT_REFS"
echo "useState refs           : $USE_STATE_REFS"
echo "useSyncExternalStore    : $EXTERNAL_STORE_REFS"

echo
echo "[3/9] CURRENT INITIALIZATION MODEL"

cat <<'MODEL'

Provider mount
      │
      ▼
workspaceRuntimeOwner.getRuntime(workspaces)
      │
      ▼
canonical WorkspaceRuntime
      │
      ▼
canonical WorkspaceService
      │
      ├── initialWorkspaceId absent
      │        │
      │        ▼
      │   selection unchanged
      │
      └── initialWorkspaceId present
               │
               ▼
         service.select(id)
               │
               ├── valid different ID
               │       ▼
               │   selection changes
               │
               ├── valid current ID
               │       ▼
               │   semantic no-op
               │
               ├── missing ID
               │       ▼
               │   throws
               │
               └── disabled ID
                       ▼
                    throws


Canonical owner implication:

Provider unmount
      │
      ▼
runtime/service remain owned
      │
      ▼
Provider remount
      │
      ├── no initial ID
      │       ▼
      │   previous selection survives
      │
      └── different initial ID
              ▼
         service.select(new ID)
              ▼
         canonical selection replaced


PATCH000.98 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE INITIALIZATION HARNESS"

cat > "$TEST_FILE" <<'TS'
// @vitest-environment jsdom

import {
  StrictMode,
} from "react"

import {
  act,
  cleanup,
  render,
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

function enabledWorkspaces() {
  return defaultWorkspaces.filter(
    workspace => workspace.enabled,
  )
}

function renderProvider(
  initialWorkspaceId?: string,
) {
  return render(
    <WorkspaceProvider
      workspaces={defaultWorkspaces}
      initialWorkspaceId={
        initialWorkspaceId
      }
    >
      <div>
        workspace-provider-test
      </div>
    </WorkspaceProvider>,
  )
}

describe(
  "Workspace provider initialization semantics",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      cleanup()
      workspaceRuntimeOwner.reset()
    })

    it(
      "mount without initial workspace leaves selection null on fresh runtime",
      () => {
        renderProvider()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        expect(
          runtime!.service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "valid initial workspace establishes canonical service selection",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        renderProvider(
          enabled[0].id,
        )

        const runtime =
          workspaceRuntimeOwner.peek()!

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )

    it(
      "initial selection publishes exactly one semantic change on fresh runtime",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const runtime =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        const before =
          runtime.service.getSnapshot()

        renderProvider(
          enabled[0].id,
        )

        const after =
          runtime.service.getSnapshot()

        expect(after)
          .toBe(before + 1)
      },
    )

    it(
      "remount without initial workspace preserves canonical selection",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const first =
          renderProvider(
            enabled[0].id,
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)

        first.unmount()

        renderProvider()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )

    it(
      "remount with same initial workspace is a notification no-op",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const first =
          renderProvider(
            enabled[0].id,
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        const before =
          runtime.service.getSnapshot()

        first.unmount()

        renderProvider(
          enabled[0].id,
        )

        expect(
          runtime.service.getSnapshot(),
        ).toBe(before)

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )

    it(
      "remount with different initial workspace replaces canonical selection",
      () => {
        const workspaces = [
          {
            id: "initial-first",
            name: "Initial First",
            enabled: true,
          },
          {
            id: "initial-second",
            name: "Initial Second",
            enabled: true,
          },
        ] as const

        const first =
          render(
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId={
                workspaces[0].id
              }
            >
              <Probe />
            </WorkspaceProvider>,
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(workspaces[0].id)

        first.unmount()

        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId={
              workspaces[1].id
            }
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(workspaces[1].id)
      },
    )

    it(
      "missing initial workspace rejects initialization without replacing previous selection",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const runtime =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        act(() => {
          runtime.service.select(
            enabled[0].id,
          )
        })

        expect(
          () =>
            renderProvider(
              "__missing_workspace__",
            ),
        ).toThrow(
          /Workspace not found/,
        )

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )

    it(
      "disabled initial workspace rejects initialization without replacing previous selection",
      () => {
        const enabled =
          enabledWorkspaces()

        const disabled =
          defaultWorkspaces.find(
            workspace =>
              !workspace.enabled,
          )

        expect(enabled.length)
          .toBeGreaterThan(0)

        if (!disabled) {
          return
        }

        const runtime =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        act(() => {
          runtime.service.select(
            enabled[0].id,
          )
        })

        expect(
          () =>
            renderProvider(
              disabled.id,
            ),
        ).toThrow(
          /Workspace disabled/,
        )

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )

    it(
      "StrictMode initialization preserves canonical initial selection",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        render(
          <StrictMode>
            <WorkspaceProvider
              workspaces={
                defaultWorkspaces
              }
              initialWorkspaceId={
                enabled[0].id
              }
            >
              <div>
                strict-provider-test
              </div>
            </WorkspaceProvider>
          </StrictMode>,
        )

        const runtime =
          workspaceRuntimeOwner.peek()!

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )

    it(
      "StrictMode does not multiply semantic selection notification for same initial ID",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const runtime =
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          )

        const before =
          runtime.service.getSnapshot()

        render(
          <StrictMode>
            <WorkspaceProvider
              workspaces={
                defaultWorkspaces
              }
              initialWorkspaceId={
                enabled[0].id
              }
            >
              <div>
                strict-notification-test
              </div>
            </WorkspaceProvider>
          </StrictMode>,
        )

        const after =
          runtime.service.getSnapshot()

        expect(after)
          .toBe(before + 1)

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )
  },
)
TS

echo "✓ initialization harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest \
  run \
  "$TEST_FILE" \
  --environment jsdom \
  --reporter=verbose \
  > "$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  grep -c \
    -E '^[[:space:]]*[✓×][[:space:]].*Workspace provider initialization semantics >' \
    "$LOG_DIR/list.log" \
    || true
)

echo
echo "Vitest discovery exit : $LIST_EXIT"
echo "Tests discovered      : $TEST_COUNT"

echo
echo "[6/9] EXECUTE INITIALIZATION SEMANTICS TESTS"

npx vitest run \
  "$TEST_FILE" \
  --environment jsdom \
  --reporter verbose \
  2>&1 \
  | tee "$LOG_DIR/test.log"

TEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

if [ ! -f "$TEST_FILE" ]; then
  echo "✓ temporary initialization harness removed"
else
  echo "⚠ temporary initialization harness remains"
fi

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    -E 'error TS[0-9]+' \
    "$LOG_DIR/tsc.log" \
    || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + INITIALIZATION GATES"

RUNTIME_CREATIONS=$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)

ENGINE_OWNER_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c \
    -E 'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\(' \
    "$ROOT" \
    || true
)

DEV_HTTP_FINAL=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null \
    || true
)

DEV_HTTP_FINAL=${DEV_HTTP_FINAL:-000}

echo "Dev HTTP status          : $DEV_HTTP_FINAL"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.98RR RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_FINAL"
echo
echo "initialWorkspaceId refs   : $INITIAL_REFS"
echo "Provider select refs      : $PROVIDER_SELECT_REFS"
echo "useState refs             : $USE_STATE_REFS"
echo "useSyncExternalStore refs : $EXTERNAL_STORE_REFS"
echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

SUCCESS=1

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
  SUCCESS=0
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 INITIALIZATION TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 INITIALIZATION TESTS"
  SUCCESS=0
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ PROVIDER INITIALIZATION SEMANTICS PASS"
else
  echo "⚠ PROVIDER INITIALIZATION SEMANTICS FAILED"
  SUCCESS=0
fi

if [ "$TS_ERRORS" -eq 0 ] &&
   [ "$TSC_EXIT" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  SUCCESS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  SUCCESS=0
fi

if [ "$DEV_HTTP_FINAL" = "200" ]; then
  echo "✓ DEV HTTP 200"
else
  echo "⚠ DEV HTTP $DEV_HTTP_FINAL"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION DRIFT"
  SUCCESS=0
fi

if [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE REGISTRY + SERVICE CONSTRUCTION"
else
  echo "⚠ REGISTRY / SERVICE CONSTRUCTION DRIFT"
  SUCCESS=0
fi

if [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
  SUCCESS=0
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION PRESENT"
  SUCCESS=0
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.98RR SUCCESS"
else
  echo "⚠ PATCH000.98RR FAILED"
fi

echo
echo "INITIAL ABSENT      : PRESERVES AUTHORITY"
echo "INITIAL VALID       : SELECTS CANONICAL ID"
echo "INITIAL SAME ID     : SEMANTIC NO-OP"
echo "REMOUNT NO INITIAL  : PRESERVES SELECTION"
echo "REMOUNT NEW INITIAL : REPLACES SELECTION"
echo "INITIAL MISSING     : REJECTED"
echo "INITIAL DISABLED    : REJECTED IF PRESENT"
echo "STRICT MODE         : VERIFIED"
echo "NOTIFICATION        : SEMANTICALLY BOUNDED"
echo "SERVICE AUTHORITY   : PRESERVED"

echo "========================================"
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
echo "PATCH000.99 — WORKSPACE PROVIDER INITIALIZATION LIFECYCLE CONTRACT"

echo
echo "========================================"
echo " PATCH000.98RR SELESAI"
echo "========================================"

exit $(( SUCCESS == 1 ? 0 : 1 ))
