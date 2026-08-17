#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.83 — WORKSPACE OUTPUT ISOLATION LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00083"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-output-isolation-lifecycle.test.ts"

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
    "$LOG_DIR/pre-tsc.log" || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://localhost:5173 \
    2>/dev/null || true
)

if [ -z "$DEV_HTTP" ]; then
  DEV_HTTP="000"
fi

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] OUTPUT ISOLATION CONTRACT AUDIT"

SNAPSHOT_FUNCTION_REFS=$(
  grep -c \
    "function snapshotWorkspace" \
    "$REGISTRY" || true
)

SNAPSHOT_CALL_REFS=$(
  grep -c \
    "snapshotWorkspace(" \
    "$REGISTRY" || true
)

DIRECT_GET_RETURN_REFS=$(
  grep -c \
    "return this.workspaces.get" \
    "$REGISTRY" || true
)

SERVICE_LIST_REFS=$(
  grep -c \
    "this.registry.list" \
    "$SERVICE" || true
)

SERVICE_GET_REFS=$(
  grep -c \
    "this.registry.get" \
    "$SERVICE" || true
)

echo "Snapshot function refs : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot call refs     : $SNAPSHOT_CALL_REFS"
echo "Direct get return refs : $DIRECT_GET_RETURN_REFS"
echo "Service list refs      : $SERVICE_LIST_REFS"
echo "Service get refs       : $SERVICE_GET_REFS"

echo
echo "[3/9] OWNERSHIP CONTRACT AUDIT"

ENGINE_GET_RUNTIME=$(
  grep -c \
    "workspaceRuntimeOwner.getRuntime" \
    "$ENGINE" || true
)

ENGINE_OWNER_RESET=$(
  grep -c \
    "workspaceRuntimeOwner.reset" \
    "$ENGINE" || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E \
    "new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\\(" \
    "$ROOT" \
    2>/dev/null |
    wc -l
)

echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[4/9] CREATE LIFECYCLE HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  afterEach,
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

function mutable(
  workspace: Workspace,
): {
  id: string
  name: string
  enabled: boolean
} {
  return workspace as {
    id: string
    name: string
    enabled: boolean
  }
}

describe(
  "Workspace output isolation lifecycle",
  () => {
    afterEach(
      () => {
        workspaceRuntimeOwner.reset()
      },
    )

    it(
      "platform start establishes canonical isolated workspace runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const first =
          runtime!.service.list()

        const second =
          runtime!.service.list()

        expect(first).toEqual(second)

        if (first.length > 0) {
          expect(first[0]).not.toBe(
            second[0],
          )
        }

        await platform.stop()
      },
    )

    it(
      "service get remains isolated throughout canonical platform runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces[0]

        expect(workspace).toBeDefined()

        const first =
          runtime!.service.get(
            workspace!.id,
          )

        const second =
          runtime!.service.get(
            workspace!.id,
          )

        expect(first).toEqual(second)

        expect(first).not.toBe(second)

        await platform.stop()
      },
    )

    it(
      "mutation through service get cannot alter canonical runtime data",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces[0]

        expect(workspace).toBeDefined()

        const exposed =
          runtime!.service.get(
            workspace!.id,
          )

        expect(exposed).toBeDefined()

        const expectedName =
          exposed!.name

        mutable(exposed!).name =
          "External Mutation"

        const reread =
          runtime!.service.get(
            workspace!.id,
          )

        expect(reread?.name).toBe(
          expectedName,
        )

        await platform.stop()
      },
    )

    it(
      "mutation through service list cannot alter canonical runtime data",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const list =
          runtime!.service.list()

        expect(list.length).toBeGreaterThan(
          0,
        )

        const target =
          list[0]!

        const expectedName =
          target.name

        mutable(target).name =
          "List Mutation"

        expect(
          runtime!.service.get(
            target.id,
          )?.name,
        ).toBe(expectedName)

        await platform.stop()
      },
    )

    it(
      "selection remains ID based while selected values are isolated",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )

        expect(workspace).toBeDefined()

        const selected =
          runtime!.service.select(
            workspace!.id,
          )

        const firstActive =
          runtime!.service.getActive()

        const secondActive =
          runtime!.service.getActive()

        expect(firstActive).toEqual(
          selected,
        )

        expect(secondActive).toEqual(
          selected,
        )

        expect(firstActive).not.toBe(
          selected,
        )

        expect(secondActive).not.toBe(
          firstActive,
        )

        await platform.stop()
      },
    )

    it(
      "mutation of selected output cannot alter active workspace state",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )

        expect(workspace).toBeDefined()

        const selected =
          runtime!.service.select(
            workspace!.id,
          )

        const expectedName =
          selected.name

        mutable(selected).name =
          "Selected Mutation"

        mutable(selected).enabled =
          false

        const active =
          runtime!.service.getActive()

        expect(active?.id).toBe(
          workspace!.id,
        )

        expect(active?.name).toBe(
          expectedName,
        )

        expect(active?.enabled).toBe(
          true,
        )

        await platform.stop()
      },
    )

    it(
      "platform stop preserves canonical isolated runtime",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtimeBefore =
          workspaceRuntimeOwner.peek()

        expect(runtimeBefore).not.toBeNull()

        await platform.stop()

        const runtimeAfter =
          workspaceRuntimeOwner.peek()

        expect(runtimeAfter).toBe(
          runtimeBefore,
        )

        const first =
          runtimeAfter!.service.list()

        const second =
          runtimeAfter!.service.list()

        expect(first).toEqual(second)

        if (first.length > 0) {
          expect(first[0]).not.toBe(
            second[0],
          )
        }
      },
    )

    it(
      "platform restart preserves runtime identity and output isolation",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtimeBefore =
          workspaceRuntimeOwner.peek()

        expect(runtimeBefore).not.toBeNull()

        await platform.stop()
        await platform.start()

        const runtimeAfter =
          workspaceRuntimeOwner.peek()

        expect(runtimeAfter).toBe(
          runtimeBefore,
        )

        const workspace =
          defaultWorkspaces[0]

        expect(workspace).toBeDefined()

        const first =
          runtimeAfter!.service.get(
            workspace!.id,
          )

        const second =
          runtimeAfter!.service.get(
            workspace!.id,
          )

        expect(first).toEqual(second)

        expect(first).not.toBe(second)

        await platform.stop()
      },
    )

    it(
      "selection survives platform restart without exposing internal workspace",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )

        expect(workspace).toBeDefined()

        const selected =
          runtime!.service.select(
            workspace!.id,
          )

        await platform.stop()
        await platform.start()

        const restartedRuntime =
          workspaceRuntimeOwner.peek()

        expect(restartedRuntime).toBe(
          runtime,
        )

        const firstActive =
          restartedRuntime!.service.getActive()

        const secondActive =
          restartedRuntime!.service.getActive()

        expect(firstActive).toEqual(
          selected,
        )

        expect(secondActive).toEqual(
          selected,
        )

        expect(firstActive).not.toBe(
          selected,
        )

        expect(secondActive).not.toBe(
          firstActive,
        )

        await platform.stop()
      },
    )

    it(
      "overlapping stop and restart preserves isolation and canonical identity",
      async () => {
        const platform =
          createPlatform()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces.find(
            candidate =>
              candidate.enabled,
          )

        expect(workspace).toBeDefined()

        runtime!.service.select(
          workspace!.id,
        )

        const stop =
          platform.stop()

        const restart =
          platform.start()

        await Promise.all([
          stop,
          restart,
        ])

        const finalRuntime =
          workspaceRuntimeOwner.peek()

        expect(finalRuntime).toBe(
          runtime,
        )

        expect(platform.isStarted).toBe(
          true,
        )

        const first =
          finalRuntime!.service.getActive()

        const second =
          finalRuntime!.service.getActive()

        expect(first?.id).toBe(
          workspace!.id,
        )

        expect(second).toEqual(first)

        expect(second).not.toBe(first)

        await platform.stop()
      },
    )
  },
)
TS

echo "✓ lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  >"$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    "workspace-output-isolation-lifecycle.test.ts" \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[6/9] EXECUTE LIFECYCLE VERIFICATION"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  >"$LOG_DIR/vitest-run.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest-run.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  >"$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" || true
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

if [ -z "$DEV_HTTP" ]; then
  DEV_HTTP="000"
fi

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceRuntime[[:space:]]*\\(" \
    src/shared src/main.tsx \
    2>/dev/null |
    grep -v "__tests__" |
    wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceRegistry[[:space:]]*\\(" \
    src/shared src/main.tsx \
    2>/dev/null |
    grep -v "__tests__" |
    wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceService[[:space:]]*\\(" \
    src/shared src/main.tsx \
    2>/dev/null |
    grep -v "__tests__" |
    wc -l
)

ENGINE_OWNER_RESET=$(
  grep -c \
    "workspaceRuntimeOwner.reset" \
    "$ENGINE" || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E \
    "new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\\(" \
    "$ROOT" \
    2>/dev/null |
    wc -l
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"
echo
echo "========================================"
echo " PATCH000.83 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"
echo
echo "Snapshot function refs    : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot call refs        : $SNAPSHOT_CALL_REFS"
echo "Direct get return refs    : $DIRECT_GET_RETURN_REFS"
echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

FAILED=0

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
  FAILED=1
fi

if [ "$TESTS_DISCOVERED" -eq 10 ]; then
  echo "✓ 10 LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
  FAILED=1
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ OUTPUT ISOLATION LIFECYCLE TESTS PASS"
else
  echo "⚠ OUTPUT ISOLATION LIFECYCLE TESTS FAILED"
  FAILED=1
fi

if [ "$SNAPSHOT_FUNCTION_REFS" -eq 1 ] &&
   [ "$DIRECT_GET_RETURN_REFS" -eq 0 ]; then
  echo "✓ OUTPUT SNAPSHOT CONTRACT PRESERVED"
else
  echo "⚠ OUTPUT SNAPSHOT CONTRACT CHANGED"
  FAILED=1
fi

if [ "$TS_ERRORS" -eq 0 ] &&
   [ "$TSC_EXIT" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  FAILED=1
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  FAILED=1
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION PATH CHANGED"
  FAILED=1
fi

if [ "$ENGINE_OWNER_RESET" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
  FAILED=1
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
  FAILED=1
fi

echo

if [ "$FAILED" -eq 0 ]; then
  echo "========================================"
  echo "✓ PATCH000.83 SUCCESS"
  echo
  echo "OUTPUT ISOLATION  : LIFECYCLE VERIFIED"
  echo "PLATFORM START    : VERIFIED"
  echo "PLATFORM STOP     : VERIFIED"
  echo "PLATFORM RESTART  : VERIFIED"
  echo "RUNTIME IDENTITY  : PRESERVED"
  echo "SELECTION STATE   : PRESERVED"
  echo "OUTPUT SNAPSHOTS  : PRESERVED"
  echo "INTERNAL MUTATION : BLOCKED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.83 FAILED"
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
echo "PATCH000.84 — WORKSPACE SNAPSHOT IMMUTABILITY CONTRACT"

echo
echo "========================================"
echo " PATCH000.83 SELESAI"
echo "========================================"

exit "$FAILED"
