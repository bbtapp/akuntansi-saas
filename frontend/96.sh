#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.96 — WORKSPACE REACTIVE NOTIFICATION LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00096"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-reactive-notification-lifecycle.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

cleanup() {
  rm -f "$TEST_FILE"
}

trap cleanup EXIT

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

PRE_TS_ERRORS="$(
  grep -c \
    -E 'error TS[0-9]+' \
    "$LOG_DIR/pre-tsc.log" \
    2>/dev/null || true
)"

DEV_HTTP="$(
  curl -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://localhost:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] NOTIFICATION CONTRACT AUDIT"

REGISTRY_SUBSCRIBE_REFS="$(
  grep -c \
    -E 'subscribe[[:space:]]*\(' \
    "$REGISTRY" \
    2>/dev/null || true
)"

REGISTRY_NOTIFY_REFS="$(
  grep -c \
    -E 'this\.notify[[:space:]]*\(' \
    "$REGISTRY" \
    2>/dev/null || true
)"

SERVICE_SUBSCRIBE_REFS="$(
  grep -c \
    -E 'subscribe[[:space:]]*\(' \
    "$SERVICE" \
    2>/dev/null || true
)"

SERVICE_PUBLISH_REFS="$(
  grep -c \
    -E 'this\.publish[[:space:]]*\(' \
    "$SERVICE" \
    2>/dev/null || true
)"

SERVICE_SNAPSHOT_REFS="$(
  grep -c \
    -E 'getSnapshot[[:space:]]*\(' \
    "$SERVICE" \
    2>/dev/null || true
)"

echo "Registry subscribe refs : $REGISTRY_SUBSCRIBE_REFS"
echo "Registry notify calls   : $REGISTRY_NOTIFY_REFS"
echo "Service subscribe refs  : $SERVICE_SUBSCRIBE_REFS"
echo "Service publish calls   : $SERVICE_PUBLISH_REFS"
echo "Service snapshot refs   : $SERVICE_SNAPSHOT_REFS"

echo
echo "[3/9] OWNERSHIP CONTRACT AUDIT"

ENGINE_GET_RUNTIME_REFS="$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)"

ENGINE_OWNER_RESET_REFS="$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -c \
    -E 'new Workspace(Runtime|Registry|Service)' \
    "$ROOT" \
    2>/dev/null || true
)"

echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME_REFS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[4/9] CREATE NOTIFICATION LIFECYCLE HARNESS"

cat > "$TEST_FILE" <<'TS'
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
  workspaceRuntimeOwner,
} from "../runtime"

import {
  PlatformBootstrap,
  defaultManifests,
} from "../../platform/bootstrap"

import {
  PlatformRuntime,
} from "../../platform/runtime"

function createPlatform():
  PlatformRuntime {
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
  "Workspace reactive notification lifecycle",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "platform start establishes canonical notification service",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const service =
          runtime!.service

        const initial =
          service.getSnapshot()

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        service.select(
          defaultWorkspaces[0].id,
        )

        expect(notifications)
          .toBe(1)

        expect(
          service.getSnapshot(),
        ).toBeGreaterThan(initial)

        unsubscribe()

        await platform.stop()
      },
    )

    it(
      "selection notification remains active during platform runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const service =
          runtime.service

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        service.select(
          defaultWorkspaces[0].id,
        )

        const afterFirst =
          service.getSnapshot()

        if (defaultWorkspaces.length > 1) {
          service.select(
            defaultWorkspaces[1].id,
          )

          expect(notifications)
            .toBe(2)

          expect(
            service.getSnapshot(),
          ).toBeGreaterThan(
            afterFirst,
          )
        } else {
          expect(notifications)
            .toBe(1)
        }

        unsubscribe()

        await platform.stop()
      },
    )

    it(
      "selecting current workspace remains notification no-op",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const service =
          workspaceRuntimeOwner
            .peek()!
            .service

        service.select(
          defaultWorkspaces[0].id,
        )

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        const before =
          service.getSnapshot()

        service.select(
          defaultWorkspaces[0].id,
        )

        expect(notifications)
          .toBe(0)

        expect(
          service.getSnapshot(),
        ).toBe(before)

        unsubscribe()

        await platform.stop()
      },
    )

    it(
      "registry membership mutation propagates through service during platform runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const service =
          runtime.service

        const registry =
          runtime.registry

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        const id =
          "__patch96_runtime_workspace__"

        registry.register({
          id,
          name:
            "PATCH96 Runtime Workspace",
          enabled: true,
        })

        expect(notifications)
          .toBe(1)

        expect(
          service.get(id),
        ).toBeDefined()

        registry.unregister(id)

        expect(notifications)
          .toBe(2)

        expect(
          service.get(id),
        ).toBeUndefined()

        unsubscribe()

        await platform.stop()
      },
    )

    it(
      "failed selection does not publish during platform runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const service =
          workspaceRuntimeOwner
            .peek()!
            .service

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        const before =
          service.getSnapshot()

        expect(
          () =>
            service.select(
              "__patch96_missing__",
            ),
        ).toThrow()

        expect(notifications)
          .toBe(0)

        expect(
          service.getSnapshot(),
        ).toBe(before)

        unsubscribe()

        await platform.stop()
      },
    )

    it(
      "platform stop preserves canonical notification service",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const service =
          runtime.service

        service.select(
          defaultWorkspaces[0].id,
        )

        const beforeStop =
          service.getSnapshot()

        await platform.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service,
        ).toBe(service)

        expect(
          service.getSnapshot(),
        ).toBe(beforeStop)

        expect(
          service.getActive()?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )
      },
    )

    it(
      "platform restart preserves runtime service and notification revision",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const service =
          runtime.service

        service.select(
          defaultWorkspaces[0].id,
        )

        const beforeStop =
          service.getSnapshot()

        await platform.stop()
        await platform.start()

        const restarted =
          workspaceRuntimeOwner.peek()!

        expect(restarted)
          .toBe(runtime)

        expect(restarted.service)
          .toBe(service)

        expect(
          service.getSnapshot(),
        ).toBe(beforeStop)

        expect(
          service.getActive()?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )

        await platform.stop()
      },
    )

    it(
      "existing subscriber remains functional across platform restart",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const service =
          workspaceRuntimeOwner
            .peek()!
            .service

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        service.select(
          defaultWorkspaces[0].id,
        )

        expect(notifications)
          .toBe(1)

        await platform.stop()
        await platform.start()

        service.clearSelection()

        expect(notifications)
          .toBe(2)

        unsubscribe()

        await platform.stop()
      },
    )

    it(
      "unsubscribe remains effective across platform restart",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const service =
          workspaceRuntimeOwner
            .peek()!
            .service

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        unsubscribe()

        await platform.stop()
        await platform.start()

        service.select(
          defaultWorkspaces[0].id,
        )

        expect(notifications)
          .toBe(0)

        await platform.stop()
      },
    )

    it(
      "overlapping stop and restart preserves canonical notification authority",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const service =
          runtime.service

        let notifications = 0

        const unsubscribe =
          service.subscribe(
            () => {
              notifications += 1
            },
          )

        service.select(
          defaultWorkspaces[0].id,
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
          platform.isStarted,
        ).toBe(true)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          workspaceRuntimeOwner
            .peek()!
            .service,
        ).toBe(service)

        service.clearSelection()

        expect(notifications)
          .toBe(2)

        expect(
          service.getActive(),
        ).toBeNull()

        unsubscribe()

        await platform.stop()
      },
    )
  },
)
TS

echo "✓ notification lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT="$(
  grep -c \
    'workspace-reactive-notification-lifecycle.test.ts >' \
    "$LOG_DIR/list.log" \
    2>/dev/null || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE NOTIFICATION LIFECYCLE VERIFICATION"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/test.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/test.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary notification lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS="$(
  grep -c \
    -E 'error TS[0-9]+' \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)"

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] FINAL OWNERSHIP + REACTIVE GATES"

DEV_HTTP_FINAL="$(
  curl -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://localhost:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP_FINAL" ] ||
  DEV_HTTP_FINAL="000"

RUNTIME_CREATIONS="$(
  grep -R \
    'new WorkspaceRuntime(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    'new WorkspaceRegistry(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    'new WorkspaceService(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)"

ENGINE_OWNER_RESET_REFS="$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -c \
    -E 'new Workspace(Runtime|Registry|Service)' \
    "$ROOT" \
    2>/dev/null || true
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
echo " PATCH000.96 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_FINAL"

echo
echo "Registry subscribe refs   : $REGISTRY_SUBSCRIBE_REFS"
echo "Registry notify calls     : $REGISTRY_NOTIFY_REFS"
echo "Service subscribe refs    : $SERVICE_SUBSCRIBE_REFS"
echo "Service publish calls     : $SERVICE_PUBLISH_REFS"
echo "Service snapshot refs     : $SERVICE_SNAPSHOT_REFS"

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
  echo "⚠ TEST DISCOVERY FAILED"
  PASS=0
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 NOTIFICATION LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
  PASS=0
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ NOTIFICATION LIFECYCLE TESTS PASS"
else
  echo "⚠ NOTIFICATION LIFECYCLE TESTS FAILED"
  PASS=0
fi

if [ "$PRE_TSC_EXIT" -eq 0 ] &&
   [ "$TSC_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  PASS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  PASS=0
fi

if [ "$DEV_HTTP_FINAL" = "200" ]; then
  echo "✓ DEV HTTP 200"
else
  echo "⚠ DEV HTTP $DEV_HTTP_FINAL"
fi

if [ "$REGISTRY_SUBSCRIBE_REFS" -ge 1 ] &&
   [ "$REGISTRY_NOTIFY_REFS" -ge 3 ]; then
  echo "✓ REGISTRY NOTIFICATION PATH PRESENT"
else
  echo "⚠ REGISTRY NOTIFICATION PATH DRIFT"
  PASS=0
fi

if [ "$SERVICE_SUBSCRIBE_REFS" -ge 1 ] &&
   [ "$SERVICE_PUBLISH_REFS" -ge 3 ] &&
   [ "$SERVICE_SNAPSHOT_REFS" -ge 1 ]; then
  echo "✓ SERVICE NOTIFICATION AUTHORITY PRESENT"
else
  echo "⚠ SERVICE NOTIFICATION AUTHORITY DRIFT"
  PASS=0
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION DRIFT"
  PASS=0
fi

if [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE OWNER RESET DRIFT"
  PASS=0
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DRIFT"
  PASS=0
fi

echo
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  echo "✓ PATCH000.96 SUCCESS"
  echo
  echo "NOTIFICATION PATH  : LIFECYCLE VERIFIED"
  echo "PLATFORM START     : VERIFIED"
  echo "PLATFORM STOP      : VERIFIED"
  echo "PLATFORM RESTART   : VERIFIED"
  echo "RUNTIME IDENTITY   : PRESERVED"
  echo "SERVICE IDENTITY   : PRESERVED"
  echo "SUBSCRIBERS        : PRESERVED"
  echo "UNSUBSCRIBE        : PRESERVED"
  echo "NO-OP NOTIFY       : SUPPRESSED"
  echo "FAILED OP NOTIFY   : SUPPRESSED"
  echo "OVERLAP LIFECYCLE  : VERIFIED"
else
  echo "⚠ PATCH000.96 FAILED"
  echo
  echo "NO PRODUCTION REPAIR SHOULD BE MADE"
  echo "UNTIL THE FAILED CONTRACT IS DIAGNOSED."
fi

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
echo "PATCH000.97 — WORKSPACE REACTIVE PROVIDER LIFECYCLE CONTRACT"

echo
echo "========================================"
echo " PATCH000.96 SELESAI"
echo "========================================"
