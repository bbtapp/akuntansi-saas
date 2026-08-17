#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.86RR9 — WORKSPACE SNAPSHOT IMMUTABILITY LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00086"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-snapshot-immutability-lifecycle.test.ts"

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
  >"$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

PRE_TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/pre-tsc.log" \
    2>/dev/null || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://localhost:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] IMMUTABILITY CONTRACT AUDIT"

FREEZE_REFS=$(
  grep -c \
    "Object\.freeze" \
    "$REGISTRY" \
    2>/dev/null || true
)

SNAPSHOT_FUNCTION_REFS=$(
  grep -c \
    "function snapshotWorkspace" \
    "$REGISTRY" \
    2>/dev/null || true
)

SNAPSHOT_TOTAL_REFS=$(
  grep -c \
    "snapshotWorkspace" \
    "$REGISTRY" \
    2>/dev/null || true
)

DIRECT_GET_RETURN_REFS=$(
  grep -cE \
    'return[[:space:]]+this\.workspaces\.get' \
    "$REGISTRY" \
    2>/dev/null || true
)

echo "Object.freeze refs      : $FREEZE_REFS"
echo "Snapshot function refs  : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot total refs     : $SNAPSHOT_TOTAL_REFS"
echo "Direct get return refs  : $DIRECT_GET_RETURN_REFS"

echo
echo "[3/9] OWNERSHIP CONTRACT AUDIT"

ENGINE_GET_RUNTIME_REFS=$(
  grep -c \
    "workspaceRuntimeOwner\.getRuntime" \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_OWNER_RESET_REFS=$(
  grep -c \
    "workspaceRuntimeOwner\.reset" \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -cE \
    "new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\(" \
    "$ROOT" \
    2>/dev/null || true
)

echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME_REFS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[4/9] CREATE LIFECYCLE HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import type {
  Workspace,
} from "../contracts"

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

type MutableWorkspace = {
  -readonly [
    Key in keyof Workspace
  ]: Workspace[Key]
}

function mutate(
  workspace: Workspace,
): void {
  const mutable =
    workspace as MutableWorkspace

  mutable.name =
    "External Mutation"
}

describe(
  "Workspace snapshot immutability lifecycle",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "platform start establishes runtime with frozen workspace outputs",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspaces =
          runtime!.service.list()

        expect(workspaces.length)
          .toBeGreaterThan(0)

        expect(
          workspaces.every(
            workspace =>
              Object.isFrozen(
                workspace,
              ),
          ),
        ).toBe(true)

        await platform.stop()
      },
    )

    it(
      "service get remains frozen during canonical platform runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const workspace =
          runtime.service.get(
            defaultWorkspaces[0].id,
          )

        expect(workspace).toBeDefined()

        expect(
          Object.isFrozen(
            workspace,
          ),
        ).toBe(true)

        await platform.stop()
      },
    )

    it(
      "mutation of service output is rejected during platform runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const id =
          defaultWorkspaces[0].id

        const workspace =
          runtime.service.get(id)!

        expect(() => {
          mutate(workspace)
        }).toThrow()

        expect(
          runtime.service.get(id)?.name,
        ).toBe(
          defaultWorkspaces[0].name,
        )

        await platform.stop()
      },
    )

    it(
      "selected workspace output is frozen",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )

        expect(workspace).toBeDefined()

        const selected =
          runtime.service.select(
            workspace!.id,
          )

        expect(
          Object.isFrozen(
            selected,
          ),
        ).toBe(true)

        await platform.stop()
      },
    )

    it(
      "active workspace output is frozen while selection remains ID based",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )!

        const selected =
          runtime.service.select(
            workspace.id,
          )

        const active =
          runtime.service.getActive()

        expect(active).not.toBeNull()

        expect(
          Object.isFrozen(
            active,
          ),
        ).toBe(true)

        expect(active?.id)
          .toBe(selected.id)

        expect(active)
          .not.toBe(selected)

        await platform.stop()
      },
    )

    it(
      "platform stop preserves canonical runtime with immutable outputs",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        await platform.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        const workspace =
          runtime.service.get(
            defaultWorkspaces[0].id,
          )

        expect(workspace).toBeDefined()

        expect(
          Object.isFrozen(
            workspace,
          ),
        ).toBe(true)
      },
    )

    it(
      "platform restart preserves runtime identity and frozen outputs",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const firstRuntime =
          workspaceRuntimeOwner.peek()!

        await platform.stop()
        await platform.start()

        const secondRuntime =
          workspaceRuntimeOwner.peek()!

        expect(secondRuntime)
          .toBe(firstRuntime)

        const workspace =
          secondRuntime.service.get(
            defaultWorkspaces[0].id,
          )

        expect(workspace).toBeDefined()

        expect(
          Object.isFrozen(
            workspace,
          ),
        ).toBe(true)

        await platform.stop()
      },
    )

    it(
      "selection survives platform restart with frozen active output",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )!

        runtime.service.select(
          workspace.id,
        )

        await platform.stop()
        await platform.start()

        const restartedRuntime =
          workspaceRuntimeOwner.peek()!

        expect(restartedRuntime)
          .toBe(runtime)

        const active =
          restartedRuntime.service.getActive()

        expect(active?.id)
          .toBe(workspace.id)

        expect(
          Object.isFrozen(
            active,
          ),
        ).toBe(true)

        await platform.stop()
      },
    )

    it(
      "mutation attempt after restart cannot alter canonical workspace data",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        await platform.stop()
        await platform.start()

        const id =
          defaultWorkspaces[0].id

        const workspace =
          runtime.service.get(id)!

        expect(() => {
          mutate(workspace)
        }).toThrow()

        expect(
          runtime.service.get(id)?.name,
        ).toBe(
          defaultWorkspaces[0].name,
        )

        await platform.stop()
      },
    )

    it(
      "overlapping stop and restart preserves identity selection and immutability",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()!

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )!

        runtime.service.select(
          workspace.id,
        )

        await platform.stop()
        await platform.start()
        await platform.stop()
        await platform.start()

        const current =
          workspaceRuntimeOwner.peek()!

        expect(current)
          .toBe(runtime)

        const active =
          current.service.getActive()

        expect(active?.id)
          .toBe(workspace.id)

        expect(
          Object.isFrozen(
            active,
          ),
        ).toBe(true)

        expect(() => {
          mutate(active!)
        }).toThrow()

        expect(
          current.service
            .getActive()
            ?.name,
        ).toBe(workspace.name)

        await platform.stop()
      },
    )
  },
)
TS

echo "✓ lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list \
  "$TEST_FILE" \
  >"$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  grep -c \
    "workspace-snapshot-immutability-lifecycle.test.ts" \
    "$LOG_DIR/list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE LIFECYCLE VERIFICATION"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/vitest.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"
trap - EXIT

echo "✓ temporary lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  >"$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    "error TS" \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)

npm run build \
  >"$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] FINAL OWNERSHIP + RUNTIME GATES"

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://localhost:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceRuntime[[:space:]]*\(" \
    src \
    2>/dev/null |
  grep -v "__tests__" |
  wc -l |
  tr -d ' '
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceRegistry[[:space:]]*\(" \
    src/shared/workspace \
    2>/dev/null |
  grep -v "__tests__" |
  wc -l |
  tr -d ' '
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceService[[:space:]]*\(" \
    src/shared/workspace \
    2>/dev/null |
  grep -v "__tests__" |
  wc -l |
  tr -d ' '
)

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
echo " PATCH000.86RR9 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Object.freeze refs        : $FREEZE_REFS"
echo "Snapshot function refs    : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot total refs       : $SNAPSHOT_TOTAL_REFS"
echo "Direct get return refs    : $DIRECT_GET_RETURN_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

[ "$FREEZE_REFS" -eq 1 ] &&
  echo "✓ SNAPSHOT FREEZE CONTRACT PRESENT" ||
  echo "⚠ SNAPSHOT FREEZE CONTRACT FAILED"

[ "$DIRECT_GET_RETURN_REFS" -eq 0 ] &&
  echo "✓ REGISTRY GET DOES NOT EXPOSE INTERNAL OBJECT" ||
  echo "⚠ DIRECT REGISTRY GET RETURN DETECTED"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_COUNT" -eq 10 ] &&
  echo "✓ 10 LIFECYCLE TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 10 TESTS"

[ "$VITEST_EXIT" -eq 0 ] &&
  echo "✓ IMMUTABILITY LIFECYCLE TESTS PASS" ||
  echo "⚠ IMMUTABILITY LIFECYCLE TESTS FAILED"

[ "$TS_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$DEV_HTTP" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $DEV_HTTP"

[ "$RUNTIME_CREATIONS" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" ||
  echo "⚠ RUNTIME CONSTRUCTION PATH CHANGED"

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] &&
  echo "✓ ENGINE PRESERVES SHARED OWNER" ||
  echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] &&
  echo "✓ ROOT OWNERSHIP CLEAN" ||
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"

PASS=1

[ "$PRE_TS_ERRORS" -eq 0 ] || PASS=0
[ "$FREEZE_REFS" -eq 1 ] || PASS=0
[ "$SNAPSHOT_FUNCTION_REFS" -eq 1 ] || PASS=0
[ "$DIRECT_GET_RETURN_REFS" -eq 0 ] || PASS=0
[ "$LIST_EXIT" -eq 0 ] || PASS=0
[ "$TEST_COUNT" -eq 10 ] || PASS=0
[ "$VITEST_EXIT" -eq 0 ] || PASS=0
[ "$TS_ERRORS" -eq 0 ] || PASS=0
[ "$BUILD_EXIT" -eq 0 ] || PASS=0
[ "$RUNTIME_CREATIONS" -eq 1 ] || PASS=0
[ "$REGISTRY_CREATIONS" -eq 1 ] || PASS=0
[ "$SERVICE_CREATIONS" -eq 1 ] || PASS=0
[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] || PASS=0
[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] || PASS=0

echo

if [ "$PASS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.86RR9 SUCCESS"
  echo
  echo "SNAPSHOT FREEZE   : LIFECYCLE VERIFIED"
  echo "PLATFORM START    : VERIFIED"
  echo "PLATFORM STOP     : VERIFIED"
  echo "PLATFORM RESTART  : VERIFIED"
  echo "RUNTIME IDENTITY  : PRESERVED"
  echo "SELECTION STATE   : PRESERVED"
  echo "SERVICE OUTPUTS   : FROZEN"
  echo "INTERNAL DATA     : PROTECTED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.86RR9 FAILED"
  echo
  echo "NO PRODUCTION REPAIR SHOULD BE MADE"
  echo "UNTIL THE FAILED CONTRACT IS DIAGNOSED."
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
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.87 — WORKSPACE REGISTRY MEMBERSHIP STABILITY CONTRACT"

echo
echo "========================================"
echo " PATCH000.86RR9 SELESAI"
echo "========================================"
