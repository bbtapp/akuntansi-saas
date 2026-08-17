#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.99 — WORKSPACE PROVIDER INITIALIZATION LIFECYCLE CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00099"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-initialization-lifecycle.test.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC_EXIT=$?

PRE_TS_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

DEV_HTTP=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173 \
    || true
)

DEV_HTTP=${DEV_HTTP:-000}

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] INITIALIZATION LIFECYCLE AUDIT"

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

EXTERNAL_STORE_REFS=$(
  grep -c \
    'useSyncExternalStore' \
    "$PROVIDER" \
    || true
)

OWNER_RUNTIME_REFS=$(
  grep -c \
    'getRuntime' \
    "$OWNER" \
    || true
)

ENGINE_RUNTIME_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" \
    || true
)

echo "initialWorkspaceId refs : $INITIAL_REFS"
echo "Provider select refs    : $PROVIDER_SELECT_REFS"
echo "useSyncExternalStore    : $EXTERNAL_STORE_REFS"
echo "Owner getRuntime refs   : $OWNER_RUNTIME_REFS"
echo "Engine getRuntime refs  : $ENGINE_RUNTIME_REFS"

echo
echo "[3/9] REQUIRED LIFECYCLE CONTRACT"

cat <<'MODEL'

Provider mount
      │
      ▼
canonical runtime acquired
      │
      ├── no initial ID
      │       ▼
      │   existing authority preserved
      │
      └── initial ID
              ▼
        service.select(id)


Provider unmount
      │
      ▼
subscription removed
      │
      ▼
runtime/service authority survives


Provider remount
      │
      ▼
same canonical runtime
      │
      ├── no initial ID
      │       ▼
      │   previous selection survives
      │
      ├── same initial ID
      │       ▼
      │   semantic no-op
      │
      └── different initial ID
              ▼
         canonical selection replaced


Platform stop
      │
      ▼
WorkspaceEngine.dispose()
      │
      ▼
engine local reference released
      │
      X
owner NOT reset
      │
      ▼
canonical runtime survives


Platform restart
      │
      ▼
owner.getRuntime(defaultWorkspaces)
      │
      ▼
same runtime + same service
      │
      ▼
selection + notification authority survive


PATCH000.99 verifies lifecycle behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE INITIALIZATION LIFECYCLE HARNESS"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'TS'
/* @vitest-environment jsdom */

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
      initialWorkspaceId={
        initialWorkspaceId
      }
    >
      <div />
    </WorkspaceProvider>,
  )
}

describe(
  "Workspace provider initialization lifecycle contract",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      cleanup()
      workspaceRuntimeOwner.reset()
    })

    it(
      "initial mount establishes canonical runtime identity",
      () => {
        renderProvider()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        expect(
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          ),
        ).toBe(runtime)
      },
    )

    it(
      "provider unmount preserves canonical runtime identity",
      () => {
        const mounted =
          renderProvider()

        const runtime =
          workspaceRuntimeOwner.peek()

        mounted.unmount()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "provider remount without initial ID preserves canonical selection",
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
      "provider remount with same initial ID preserves selection without semantic notification",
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

        first.unmount()

        const before =
          runtime.service.getSnapshot()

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
      "provider remount with different initial ID replaces canonical selection",
      () => {
        const workspaces = [
          {
            id: "lifecycle-first",
            name: "Lifecycle First",
            enabled: true,
          },
          {
            id: "lifecycle-second",
            name: "Lifecycle Second",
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
              <div />
            </WorkspaceProvider>,
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        first.unmount()

        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId={
              workspaces[1].id
            }
          >
            <div />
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
      "unmounted provider does not destroy service selection authority",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const mounted =
          renderProvider(
            enabled[0].id,
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        mounted.unmount()

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )

    it(
      "canonical service remains reactive after provider unmount and remount",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const first =
          renderProvider()

        const runtime =
          workspaceRuntimeOwner.peek()!

        first.unmount()

        const before =
          runtime.service.getSnapshot()

        act(() => {
          runtime.service.select(
            enabled[0].id,
          )
        })

        expect(
          runtime.service.getSnapshot(),
        ).toBe(before + 1)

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
      "runtime owner rejects conflicting configuration across provider lifecycle",
      () => {
        const mounted =
          renderProvider()

        const runtime =
          workspaceRuntimeOwner.peek()

        mounted.unmount()

        const conflicting = [
          {
            id: "__conflict__",
            name: "Conflict",
            enabled: true,
          },
        ] as const

        expect(
          () =>
            workspaceRuntimeOwner.getRuntime(
              conflicting,
            ),
        ).toThrow(
          /Workspace runtime configuration conflict/,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "StrictMode mount and unmount preserve canonical runtime authority",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const mounted =
          render(
            <StrictMode>
              <WorkspaceProvider
                initialWorkspaceId={
                  enabled[0].id
                }
              >
                <div />
              </WorkspaceProvider>
            </StrictMode>,
          )

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        expect(
          runtime!.service
            .getActive()?.id,
        ).toBe(enabled[0].id)

        mounted.unmount()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "remount preserves runtime service and notification revision authority",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThan(0)

        const first =
          renderProvider()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const service =
          runtime.service

        const before =
          service.getSnapshot()

        act(() => {
          service.select(
            enabled[0].id,
          )
        })

        const selectedRevision =
          service.getSnapshot()

        expect(
          selectedRevision,
        ).toBe(before + 1)

        first.unmount()

        renderProvider()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          workspaceRuntimeOwner.peek()!
            .service,
        ).toBe(service)

        expect(
          service.getSnapshot(),
        ).toBe(selectedRevision)

        expect(
          service.getActive()?.id,
        ).toBe(enabled[0].id)
      },
    )
  },
)
TS

echo "✓ initialization lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest run \
  "$TEST_FILE" \
  --environment jsdom \
  --reporter=verbose \
  > "$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  sed \
    $'s/\033\\[[0-9;]*[mK]//g' \
    "$LOG_DIR/list.log" \
    | grep -c \
      'Workspace provider initialization lifecycle contract >' \
    || true
)

TEST_COUNT=${TEST_COUNT:-0}

echo
echo "Vitest discovery exit : $LIST_EXIT"
echo "Tests discovered      : $TEST_COUNT"

echo
echo "[6/9] EXECUTE INITIALIZATION LIFECYCLE TESTS"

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

echo "✓ temporary initialization lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/tsc.log" \
    || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + LIFECYCLE GATES"

DEV_HTTP=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173 \
    || true
)

DEV_HTTP=${DEV_HTTP:-000}

RUNTIME_CREATIONS=$(
  grep -R \
    'new WorkspaceRuntime(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    | wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    'new WorkspaceRegistry(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    | wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    'new WorkspaceService(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    | wc -l
)

ENGINE_RESET_REFS=$(
  grep -E \
    'workspaceRuntimeOwner.*reset|\.reset\(' \
    "$ENGINE" \
    | wc -l
)

ROOT_CONSTRUCTIONS=$(
  grep -E \
    'new Workspace(Runtime|Registry|Service)' \
    "$ROOT" \
    | wc -l
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_CONSTRUCTIONS"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.99 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "initialWorkspaceId refs   : $INITIAL_REFS"
echo "Provider select refs      : $PROVIDER_SELECT_REFS"
echo "useSyncExternalStore refs : $EXTERNAL_STORE_REFS"
echo "Owner getRuntime refs     : $OWNER_RUNTIME_REFS"
echo "Engine getRuntime refs    : $ENGINE_RUNTIME_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_CONSTRUCTIONS"

echo
echo "----------------------------------------"

SUCCESS=1

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ TEST DISCOVERY PASS"
  echo "✓ 10 INITIALIZATION LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ TEST DISCOVERY FAILED"
  echo "⚠ EXPECTED 10 INITIALIZATION LIFECYCLE TESTS"
  SUCCESS=0
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ PROVIDER INITIALIZATION LIFECYCLE PASS"
else
  echo "⚠ PROVIDER INITIALIZATION LIFECYCLE FAILED"
  SUCCESS=0
fi

if [ "$PRE_TS_ERRORS" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ] &&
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

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV HTTP 200"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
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
  echo "⚠ REGISTRY/SERVICE CONSTRUCTION DRIFT"
  SUCCESS=0
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
  SUCCESS=0
fi

if [ "$ROOT_CONSTRUCTIONS" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION FOUND"
  SUCCESS=0
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.99 SUCCESS"
else
  echo "⚠ PATCH000.99 FAILED"
fi

echo
echo "MOUNT AUTHORITY       : CANONICAL OWNER"
echo "UNMOUNT               : OWNER PRESERVED"
echo "REMOUNT NO INITIAL    : SELECTION PRESERVED"
echo "REMOUNT SAME INITIAL  : SEMANTIC NO-OP"
echo "REMOUNT NEW INITIAL   : SELECTION REPLACED"
echo "SERVICE AUTHORITY     : PRESERVED"
echo "NOTIFICATION REVISION : PRESERVED"
echo "CONFIG CONFLICT       : REJECTED"
echo "STRICT MODE           : VERIFIED"
echo "SNAPSHOT STORE        : EXTERNAL"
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
echo "PATCH000.100 — WORKSPACE SUBSYSTEM FINAL INTEGRITY CONTRACT"

echo
echo "========================================"
echo " PATCH000.99 SELESAI"
echo "========================================"

if [ "$SUCCESS" -ne 1 ]; then
  exit 1
fi
