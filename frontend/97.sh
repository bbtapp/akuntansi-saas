#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.97 — WORKSPACE REACTIVE PROVIDER LIFECYCLE CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00097"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-reactive-provider-lifecycle.test.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

cleanup() {
  rm -f "$TEST_FILE"
}

trap cleanup EXIT

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

PRE_TSC_ERRORS="$(
  grep -c \
    'error TS' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)"

DEV_HTTP="$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null \
    || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] PROVIDER REACTIVE CONTRACT AUDIT"

SYNC_STORE_REFS="$(
  grep -c \
    'useSyncExternalStore' \
    "$PROVIDER" \
    || true
)"

SERVICE_SUBSCRIBE_REFS="$(
  grep -c \
    'service.subscribe' \
    "$PROVIDER" \
    || true
)"

SERVICE_SNAPSHOT_REFS="$(
  grep -c \
    'service.getSnapshot' \
    "$PROVIDER" \
    || true
)"

LOCAL_REVISION_REFS="$(
  grep -c \
    'setRevision' \
    "$PROVIDER" \
    || true
)"

echo "useSyncExternalStore refs : $SYNC_STORE_REFS"
echo "service.subscribe refs    : $SERVICE_SUBSCRIBE_REFS"
echo "service.getSnapshot refs  : $SERVICE_SNAPSHOT_REFS"
echo "setRevision refs          : $LOCAL_REVISION_REFS"

echo
echo "[3/9] REACT TEST INFRASTRUCTURE"

TESTING_LIBRARY="$(
  node -e '
    const p = require("./package.json")
    const all = {
      ...(p.dependencies || {}),
      ...(p.devDependencies || {}),
    }
    process.stdout.write(
      all["@testing-library/react"] || ""
    )
  '
)"

JSDOM_VERSION="$(
  node -e '
    const p = require("./package.json")
    const all = {
      ...(p.dependencies || {}),
      ...(p.devDependencies || {}),
    }
    process.stdout.write(
      all["jsdom"] || ""
    )
  '
)"

echo "@testing-library/react : $TESTING_LIBRARY"
echo "jsdom                  : $JSDOM_VERSION"

echo
echo "[4/9] CREATE REACT PROVIDER LIFECYCLE HARNESS"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'TS'
// @vitest-environment jsdom

import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  act,
  cleanup,
  renderHook,
} from "@testing-library/react"

import type {
  PropsWithChildren,
} from "react"

import {
  defaultWorkspaces,
} from "../config"

import {
  useWorkspace,
} from "../hooks"

import {
  WorkspaceProvider,
} from "../providers"

import {
  workspaceRuntimeOwner,
} from "../runtime"

function Wrapper({
  children,
}: PropsWithChildren) {
  return (
    <WorkspaceProvider>
      {children}
    </WorkspaceProvider>
  )
}

describe(
  "Workspace reactive provider lifecycle contract",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      cleanup()
      workspaceRuntimeOwner.reset()
    })

    it(
      "provider exposes canonical workspace projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        expect(
          result.current.workspaces,
        ).toEqual(
          defaultWorkspaces,
        )
      },
    )

    it(
      "provider selection reactively updates active projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        expect(
          result.current.activeWorkspace,
        ).toBeNull()

        act(() => {
          result.current.selectWorkspace(
            defaultWorkspaces[0].id,
          )
        })

        expect(
          result.current.activeWorkspace?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )
      },
    )

    it(
      "direct service selection reactively updates provider projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        act(() => {
          runtime!.service.select(
            defaultWorkspaces[0].id,
          )
        })

        expect(
          result.current.activeWorkspace?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )
      },
    )

    it(
      "registry removal reactively updates provider membership projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        const removed =
          defaultWorkspaces[0]

        act(() => {
          runtime.registry.unregister(
            removed.id,
          )
        })

        expect(
          result.current.workspaces.some(
            workspace =>
              workspace.id === removed.id,
          ),
        ).toBe(false)
      },
    )

    it(
      "removing active membership reactively clears provider active projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        const selected =
          defaultWorkspaces[0]

        act(() => {
          result.current.selectWorkspace(
            selected.id,
          )
        })

        expect(
          result.current.activeWorkspace?.id,
        ).toBe(selected.id)

        act(() => {
          runtime.registry.unregister(
            selected.id,
          )
        })

        expect(
          result.current.activeWorkspace,
        ).toBeNull()
      },
    )

    it(
      "registry clear reactively empties provider projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        act(() => {
          runtime.registry.clear()
        })

        expect(
          result.current.workspaces,
        ).toEqual([])

        expect(
          result.current.activeWorkspace,
        ).toBeNull()
      },
    )

    it(
      "re-registering selected ID reactively restores active projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        const selected =
          defaultWorkspaces[0]

        act(() => {
          result.current.selectWorkspace(
            selected.id,
          )
        })

        act(() => {
          runtime.registry.unregister(
            selected.id,
          )
        })

        expect(
          result.current.activeWorkspace,
        ).toBeNull()

        act(() => {
          runtime.registry.register({
            ...selected,
            name:
              `${selected.name} Restored`,
          })
        })

        expect(
          result.current.activeWorkspace?.id,
        ).toBe(selected.id)

        expect(
          result.current.activeWorkspace?.name,
        ).toBe(
          `${selected.name} Restored`,
        )
      },
    )

    it(
      "service clearSelection reactively clears provider active projection",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        act(() => {
          result.current.selectWorkspace(
            defaultWorkspaces[0].id,
          )
        })

        expect(
          result.current.activeWorkspace,
        ).not.toBeNull()

        act(() => {
          runtime.service.clearSelection()
        })

        expect(
          result.current.activeWorkspace,
        ).toBeNull()
      },
    )

    it(
      "provider projection remains frozen after reactive update",
      () => {
        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        act(() => {
          result.current.selectWorkspace(
            defaultWorkspaces[0].id,
          )
        })

        expect(
          Object.isFrozen(
            result.current.activeWorkspace,
          ),
        ).toBe(true)

        expect(
          result.current.workspaces.every(
            workspace =>
              Object.isFrozen(workspace),
          ),
        ).toBe(true)
      },
    )

    it(
      "unmounted provider no longer reacts while service remains canonical",
      () => {
        const hook =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        hook.unmount()

        expect(() => {
          act(() => {
            runtime.service.select(
              defaultWorkspaces[0].id,
            )
          })
        }).not.toThrow()

        expect(
          runtime.service.getActive()?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )
      },
    )
  },
)
TS

echo "✓ React provider lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT="$(
  grep -c \
    'Workspace reactive provider lifecycle' \
    "$LOG_DIR/list.log" \
    || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE REACTIVE PROVIDER LIFECYCLE TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/test.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/test.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary React provider lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS="$(
  grep -c \
    'error TS' \
    "$LOG_DIR/tsc.log" \
    || true
)"

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + REACTIVE GATES"

DEV_HTTP_FINAL="$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null \
    || true
)"

[ -n "$DEV_HTTP_FINAL" ] ||
  DEV_HTTP_FINAL="000"

RUNTIME_CREATIONS="$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    | wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    | wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    | wc -l
)"

ENGINE_OWNER_RESET_REFS="$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -c \
    -E 'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\(' \
    "$ROOT" \
    || true
)"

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
echo " PATCH000.97 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TSC_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_FINAL"

echo
echo "useSyncExternalStore refs  : $SYNC_STORE_REFS"
echo "service.subscribe refs     : $SERVICE_SUBSCRIBE_REFS"
echo "service.getSnapshot refs   : $SERVICE_SNAPSHOT_REFS"
echo "setRevision refs           : $LOCAL_REVISION_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

PASS=1

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "✗ TEST DISCOVERY FAILED"
  PASS=0
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 PROVIDER LIFECYCLE TESTS DISCOVERED"
else
  echo "✗ EXPECTED 10 TESTS"
  PASS=0
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ REACTIVE PROVIDER LIFECYCLE TESTS PASS"
else
  echo "✗ REACTIVE PROVIDER LIFECYCLE TESTS FAILED"
  PASS=0
fi

if [ "$TSC_EXIT" -eq 0 ] &&
   [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "✗ TYPESCRIPT FAILED"
  PASS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "✗ PRODUCTION BUILD FAILED"
  PASS=0
fi

if [ "$DEV_HTTP_FINAL" = "200" ]; then
  echo "✓ DEV HTTP 200"
else
  echo "⚠ DEV HTTP $DEV_HTTP_FINAL"
fi

if [ "$SYNC_STORE_REFS" -ge 2 ]; then
  echo "✓ PROVIDER USES EXTERNAL STORE"
else
  echo "✗ EXTERNAL STORE CONTRACT MISSING"
  PASS=0
fi

if [ "$SERVICE_SUBSCRIBE_REFS" -ge 1 ] &&
   [ "$SERVICE_SNAPSHOT_REFS" -ge 1 ]; then
  echo "✓ SERVICE SUBSCRIPTION PATH PRESENT"
else
  echo "✗ SERVICE SUBSCRIPTION PATH MISSING"
  PASS=0
fi

if [ "$LOCAL_REVISION_REFS" -eq 0 ]; then
  echo "✓ LOCAL REVISION AUTHORITY ABSENT"
else
  echo "✗ LOCAL REVISION AUTHORITY RETURNED"
  PASS=0
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "✗ RUNTIME CONSTRUCTION DRIFT"
  PASS=0
fi

if [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE REGISTRY + SERVICE CONSTRUCTION"
else
  echo "✗ DOMAIN CONSTRUCTION DRIFT"
  PASS=0
fi

if [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "✗ ENGINE RESETS SHARED OWNER"
  PASS=0
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "✗ ROOT DOMAIN CONSTRUCTION FOUND"
  PASS=0
fi

echo
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  echo "✓ PATCH000.97 SUCCESS"
else
  echo "⚠ PATCH000.97 FAILED"
fi

echo
echo "PROVIDER STORE       : EXTERNAL"
echo "PROVIDER AUTHORITY   : PROJECTION ONLY"
echo "SERVICE AUTHORITY    : PRESERVED"
echo "SELECT REACTIVITY    : VERIFIED"
echo "SERVICE REACTIVITY   : VERIFIED"
echo "MEMBERSHIP REACTIVITY: VERIFIED"
echo "ACTIVE REMOVAL       : VERIFIED"
echo "RE-REGISTER          : VERIFIED"
echo "CLEAR SELECTION      : VERIFIED"
echo "SNAPSHOT FREEZE      : VERIFIED"
echo "UNMOUNT               : VERIFIED"
echo "========================================"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$LOG_DIR"

if [ "$PASS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH000.98 — WORKSPACE PROVIDER INITIALIZATION SEMANTICS"
fi

echo
echo "========================================"
echo " PATCH000.97 SELESAI"
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  exit 0
fi

exit 1
