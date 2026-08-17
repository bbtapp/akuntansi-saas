#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.91 — WORKSPACE PROVIDER AUTHORITY LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00091"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-authority-lifecycle.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

cleanup() {
  rm -f "$TEST_FILE"
}

trap cleanup EXIT

echo
echo "[1/9] BASELINE"

PRE_TS_ERRORS="$(
  npx tsc --noEmit \
    > "$LOG_DIR/pre-ts.log" 2>&1
  STATUS=$?

  if [ "$STATUS" -eq 0 ]; then
    echo 0
  else
    grep -c \
      'error TS[0-9]' \
      "$LOG_DIR/pre-ts.log" \
      2>/dev/null || true
  fi
)"

DEV_HTTP="$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] PROVIDER AUTHORITY CONTRACT AUDIT"

PROVIDER_WORKSPACE_STATE="$(
  grep -Ec \
    'useState[^(]*\([^)]*Workspace|useState[[:space:]]*<[^>]*Workspace' \
    "$PROVIDER" \
    2>/dev/null || true
)"

SET_ACTIVE_REFS="$(
  grep -c \
    'setActiveWorkspace' \
    "$PROVIDER" \
    2>/dev/null || true
)"

SERVICE_ACTIVE_READS="$(
  grep -c \
    'service\.getActive' \
    "$PROVIDER" \
    2>/dev/null || true
)"

SERVICE_SELECT_REFS="$(
  grep -c \
    'service\.select' \
    "$PROVIDER" \
    2>/dev/null || true
)"

REVISION_REFS="$(
  grep -c \
    'setRevision' \
    "$PROVIDER" \
    2>/dev/null || true
)"

echo "Provider Workspace state : $PROVIDER_WORKSPACE_STATE"
echo "setActiveWorkspace refs  : $SET_ACTIVE_REFS"
echo "Service active reads     : $SERVICE_ACTIVE_READS"
echo "Service select refs      : $SERVICE_SELECT_REFS"
echo "Revision trigger refs    : $REVISION_REFS"

echo
echo "[3/9] OWNERSHIP + IMMUTABILITY AUDIT"

FREEZE_REFS="$(
  grep -c \
    'Object\.freeze' \
    "$REGISTRY" \
    2>/dev/null || true
)"

ENGINE_OWNER_REFS="$(
  grep -c \
    'workspaceRuntimeOwner\.getRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)"

ENGINE_OWNER_RESET_REFS="$(
  grep -c \
    'workspaceRuntimeOwner\.reset' \
    "$ENGINE" \
    2>/dev/null || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -Ec \
    'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$ROOT" \
    2>/dev/null || true
)"

echo "Object.freeze refs       : $FREEZE_REFS"
echo "Engine getRuntime refs   : $ENGINE_OWNER_REFS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[4/9] CREATE AUTHORITY LIFECYCLE HARNESS"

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
  "Workspace provider authority lifecycle",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "platform start establishes canonical service authority",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        expect(
          runtime!.service.getActive(),
        ).toBeNull()

        await platform.stop()
      },
    )

    it(
      "selection authority remains service controlled during platform runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const selected =
          runtime.service.select(
            defaultWorkspaces[0].id,
          )

        expect(selected.id)
          .toBe(defaultWorkspaces[0].id)

        expect(
          runtime.service.getActive()?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )

        await platform.stop()
      },
    )

    it(
      "active projection is resolved from service authority",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        runtime.service.select(
          defaultWorkspaces[0].id,
        )

        const first =
          runtime.service.getActive()

        const second =
          runtime.service.getActive()

        expect(first).not.toBeNull()
        expect(second).not.toBeNull()

        expect(first).toEqual(second)

        expect(first).not.toBe(
          second,
        )

        await platform.stop()
      },
    )

    it(
      "active projection remains frozen and isolated",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        runtime.service.select(
          defaultWorkspaces[0].id,
        )

        const active =
          runtime.service.getActive()

        expect(active).not.toBeNull()

        expect(
          Object.isFrozen(active),
        ).toBe(true)

        const again =
          runtime.service.getActive()

        expect(again).not.toBeNull()

        expect(active).not.toBe(
          again,
        )

        await platform.stop()
      },
    )

    it(
      "removing active membership makes service projection null",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const id =
          defaultWorkspaces[0].id

        runtime.service.select(id)

        runtime.registry.unregister(id)

        expect(
          runtime.service.getActive(),
        ).toBeNull()

        await platform.stop()
      },
    )

    it(
      "re-registering selected ID restores service projection",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const workspace =
          defaultWorkspaces[0]

        runtime.service.select(
          workspace.id,
        )

        runtime.registry.unregister(
          workspace.id,
        )

        expect(
          runtime.service.getActive(),
        ).toBeNull()

        runtime.registry.register(
          workspace,
        )

        const active =
          runtime.service.getActive()

        expect(active?.id)
          .toBe(workspace.id)

        expect(
          Object.isFrozen(active),
        ).toBe(true)

        await platform.stop()
      },
    )

    it(
      "platform stop preserves canonical service authority state",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        runtime.service.select(
          defaultWorkspaces[0].id,
        )

        const canonical =
          runtime

        await platform.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          canonical.service.getActive()?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )
      },
    )

    it(
      "platform restart preserves runtime identity and selection authority",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        runtime.service.select(
          defaultWorkspaces[0].id,
        )

        await platform.stop()
        await platform.start()

        const restarted =
          workspaceRuntimeOwner.peek()

        expect(restarted)
          .toBe(runtime)

        expect(
          restarted!.service
            .getActive()?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )

        await platform.stop()
      },
    )

    it(
      "failed selection after restart preserves previous authority",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        runtime.service.select(
          defaultWorkspaces[0].id,
        )

        await platform.stop()
        await platform.start()

        expect(() =>
          runtime.service.select(
            "__missing_workspace__",
          ),
        ).toThrow()

        expect(
          runtime.service.getActive()?.id,
        ).toBe(
          defaultWorkspaces[0].id,
        )

        await platform.stop()
      },
    )

    it(
      "overlapping stop and restart preserves canonical projection authority",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        runtime.service.select(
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

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical)
          .toBe(runtime)

        const active =
          canonical!.service
            .getActive()

        expect(active?.id)
          .toBe(
            defaultWorkspaces[0].id,
          )

        expect(
          Object.isFrozen(active),
        ).toBe(true)

        await platform.stop()
      },
    )
  },
)
TS

echo "✓ authority lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT="$(
  grep -c \
    'workspace-provider-authority-lifecycle.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE AUTHORITY LIFECYCLE VERIFICATION"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/vitest.log"

VITEST_EXIT="${PIPESTATUS[0]}"

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary authority lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/ts.log" 2>&1

TS_EXIT=$?

if [ "$TS_EXIT" -eq 0 ]; then
  TS_ERRORS=0
else
  TS_ERRORS="$(
    grep -c \
      'error TS[0-9]' \
      "$LOG_DIR/ts.log" \
      2>/dev/null || true
  )"
fi

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] FINAL OWNERSHIP + AUTHORITY GATES"

DEV_HTTP="$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
    | wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src \
    | wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src \
    | wc -l
)"

ENGINE_OWNER_RESET_REFS="$(
  grep -c \
    'workspaceRuntimeOwner\.reset' \
    "$ENGINE" \
    2>/dev/null || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -Ec \
    'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$ROOT" \
    2>/dev/null || true
)"

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.91 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Provider Workspace state  : $PROVIDER_WORKSPACE_STATE"
echo "setActiveWorkspace refs   : $SET_ACTIVE_REFS"
echo "Service active reads      : $SERVICE_ACTIVE_READS"
echo "Service select refs       : $SERVICE_SELECT_REFS"
echo "Revision trigger refs     : $REVISION_REFS"
echo "Object.freeze refs        : $FREEZE_REFS"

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
  echo "✓ 10 AUTHORITY LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
  PASS=0
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ PROVIDER AUTHORITY LIFECYCLE TESTS PASS"
else
  echo "⚠ PROVIDER AUTHORITY LIFECYCLE TESTS FAILED"
  PASS=0
fi

if [ "$PROVIDER_WORKSPACE_STATE" -eq 0 ] &&
   [ "$SET_ACTIVE_REFS" -eq 0 ]; then
  echo "✓ PROVIDER REMAINS PROJECTION ONLY"
else
  echo "⚠ PROVIDER SECONDARY AUTHORITY DETECTED"
  PASS=0
fi

if [ "$SERVICE_ACTIVE_READS" -ge 1 ] &&
   [ "$SERVICE_SELECT_REFS" -ge 1 ]; then
  echo "✓ SERVICE AUTHORITY PATH PRESENT"
else
  echo "⚠ SERVICE AUTHORITY PATH MISSING"
  PASS=0
fi

if [ "$FREEZE_REFS" -ge 1 ]; then
  echo "✓ SNAPSHOT FREEZE CONTRACT PRESENT"
else
  echo "⚠ SNAPSHOT FREEZE CONTRACT MISSING"
  PASS=0
fi

if [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS"
  PASS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  PASS=0
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV HTTP 200"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION COUNT CHANGED"
  PASS=0
fi

if [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
  PASS=0
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
  PASS=0
fi

echo
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  echo "✓ PATCH000.91 SUCCESS"
  echo
  echo "SERVICE AUTHORITY   : LIFECYCLE VERIFIED"
  echo "PROVIDER ROLE       : PROJECTION VERIFIED"
  echo "PLATFORM START      : VERIFIED"
  echo "PLATFORM STOP       : VERIFIED"
  echo "PLATFORM RESTART    : VERIFIED"
  echo "RUNTIME IDENTITY    : PRESERVED"
  echo "SELECTION AUTHORITY : PRESERVED"
  echo "MEMBERSHIP RESOLVE  : SERVICE CONTROLLED"
  echo "SNAPSHOT FREEZE     : PRESERVED"
  echo "SNAPSHOT ISOLATION  : PRESERVED"
else
  echo "⚠ PATCH000.91 FAILED"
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

if [ "$PASS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH000.92 — WORKSPACE PROVIDER REACTIVE PROJECTION CONTRACT"
fi

echo
echo "========================================"
echo " PATCH000.91 SELESAI"
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  exit 0
fi

exit 1
