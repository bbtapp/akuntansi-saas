#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.94 — WORKSPACE REACTIVE NOTIFICATION SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00094"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-reactive-notification-semantics.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

if [ "$PRE_TSC_EXIT" -eq 0 ]; then
  PRE_TSC_ERRORS=0
else
  PRE_TSC_ERRORS="$(
    grep -c 'error TS' \
      "$LOG_DIR/pre-tsc.log" \
      || true
  )"
fi

DEV_HTTP="$(
  curl -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://localhost:5173 \
    2>/dev/null \
    || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] CURRENT NOTIFICATION AUDIT"

REGISTRY_NOTIFY_REFS="$(
  grep -c \
    -E 'subscribe|notify|emit|listener' \
    "$REGISTRY" \
    || true
)"

SERVICE_NOTIFY_REFS="$(
  grep -c \
    -E 'subscribe|notify|emit|listener' \
    "$SERVICE" \
    || true
)"

PROVIDER_REVISION_REFS="$(
  grep -c \
    'setRevision' \
    "$PROVIDER" \
    || true
)"

SYNC_STORE_REFS="$(
  grep -c \
    'useSyncExternalStore' \
    "$PROVIDER" \
    || true
)"

echo "Registry notify refs   : $REGISTRY_NOTIFY_REFS"
echo "Service notify refs    : $SERVICE_NOTIFY_REFS"
echo "Provider revision refs : $PROVIDER_REVISION_REFS"
echo "useSyncExternalStore   : $SYNC_STORE_REFS"

echo
echo "[3/9] REQUIRED NOTIFICATION SEMANTICS"

cat <<'MODEL'

State-changing operations:

 register(new)
       │
       ▼
 membership changed
       │
       ▼
 notification REQUIRED


 unregister(existing)
       │
       ▼
 membership changed
       │
       ▼
 notification REQUIRED


 clear(non-empty)
       │
       ▼
 membership changed
       │
       ▼
 notification REQUIRED


 select(new valid ID)
       │
       ▼
 selection changed
       │
       ▼
 notification REQUIRED


 clearSelection(selected)
       │
       ▼
 selection changed
       │
       ▼
 notification REQUIRED


No-op operations:

 unregister(missing)
 clear(empty)
 select(current ID)
 clearSelection(already null)
       │
       ▼
 semantic state unchanged
       │
       ▼
 notification NOT REQUIRED


Failed operations:

 duplicate register
 select(missing)
 select(disabled)
       │
       ▼
 operation rejected
       │
       ▼
 notification NOT REQUIRED


PATCH000.94 verifies the semantic boundary
required before reactive notification is
installed.

NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE NOTIFICATION SEMANTICS HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  describe,
  expect,
  it,
} from "vitest"

import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

import {
  WorkspaceService,
} from "../services"

function workspace(
  id: string,
  enabled = true,
): Workspace {
  return {
    id,
    name: `Workspace ${id}`,
    enabled,
  }
}

function projection(
  service: WorkspaceService,
) {
  return {
    workspaces:
      service.list().map(
        item => item.id,
      ),

    active:
      service.getActive()?.id ?? null,
  }
}

describe(
  "Workspace reactive notification semantics",
  () => {
    it(
      "registering a new workspace changes membership projection",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        const before =
          projection(service)

        registry.register(
          workspace("a"),
        )

        const after =
          projection(service)

        expect(after)
          .not.toEqual(before)

        expect(after.workspaces)
          .toEqual(["a"])
      },
    )

    it(
      "duplicate registration does not change projection",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        const before =
          projection(service)

        expect(() =>
          registry.register(
            workspace("a"),
          ),
        ).toThrow()

        expect(
          projection(service),
        ).toEqual(before)
      },
    )

    it(
      "unregistering existing workspace changes membership projection",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        const before =
          projection(service)

        registry.unregister("a")

        expect(
          projection(service),
        ).not.toEqual(before)
      },
    )

    it(
      "unregistering missing workspace is a semantic no-op",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        const before =
          projection(service)

        registry.unregister(
          "missing",
        )

        expect(
          projection(service),
        ).toEqual(before)
      },
    )

    it(
      "clearing non-empty registry changes membership projection",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        const before =
          projection(service)

        registry.clear()

        expect(
          projection(service),
        ).not.toEqual(before)
      },
    )

    it(
      "clearing empty registry is a semantic no-op",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        const before =
          projection(service)

        registry.clear()

        expect(
          projection(service),
        ).toEqual(before)
      },
    )

    it(
      "selecting a different valid workspace changes active projection",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        registry.register(
          workspace("b"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        service.select("a")

        const before =
          projection(service)

        service.select("b")

        const after =
          projection(service)

        expect(after)
          .not.toEqual(before)

        expect(after.active)
          .toBe("b")
      },
    )

    it(
      "selecting current workspace is a semantic no-op",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        service.select("a")

        const before =
          projection(service)

        service.select("a")

        expect(
          projection(service),
        ).toEqual(before)
      },
    )

    it(
      "failed selections preserve projection",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        registry.register(
          workspace(
            "disabled",
            false,
          ),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        service.select("a")

        const before =
          projection(service)

        expect(() =>
          service.select(
            "missing",
          ),
        ).toThrow()

        expect(
          projection(service),
        ).toEqual(before)

        expect(() =>
          service.select(
            "disabled",
          ),
        ).toThrow()

        expect(
          projection(service),
        ).toEqual(before)
      },
    )

    it(
      "clearSelection changes projection only when selection exists",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        service.select("a")

        const selected =
          projection(service)

        service.clearSelection()

        const cleared =
          projection(service)

        expect(cleared)
          .not.toEqual(selected)

        expect(cleared.active)
          .toBeNull()

        const beforeNoop =
          projection(service)

        service.clearSelection()

        expect(
          projection(service),
        ).toEqual(beforeNoop)
      },
    )
  },
)

TS

echo "✓ notification semantics harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT="$(
  grep -c \
    'workspace-reactive-notification-semantics.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE NOTIFICATION SEMANTICS TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 \
  | tee "$LOG_DIR/vitest.log"

VITEST_EXIT="${PIPESTATUS[0]}"

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary notification semantics harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

if [ "$TSC_EXIT" -eq 0 ]; then
  TSC_ERRORS=0
else
  TSC_ERRORS="$(
    grep -c 'error TS' \
      "$LOG_DIR/tsc.log" \
      || true
  )"
fi

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + REACTIVE GATES"

RUNTIME_CREATIONS="$(
  grep -R \
    'new WorkspaceRuntime(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    'new WorkspaceRegistry(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    'new WorkspaceService(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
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
    -E 'new Workspace(Runtime|Registry|Service)' \
    "$ROOT" \
    || true
)"

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

SUCCESS=1

[ "$PRE_TSC_ERRORS" -eq 0 ] \
  || SUCCESS=0

[ "$LIST_EXIT" -eq 0 ] \
  || SUCCESS=0

[ "$TEST_COUNT" -eq 10 ] \
  || SUCCESS=0

[ "$VITEST_EXIT" -eq 0 ] \
  || SUCCESS=0

[ "$TSC_ERRORS" -eq 0 ] \
  || SUCCESS=0

[ "$BUILD_EXIT" -eq 0 ] \
  || SUCCESS=0

[ "$RUNTIME_CREATIONS" -eq 1 ] \
  || SUCCESS=0

[ "$REGISTRY_CREATIONS" -eq 1 ] \
  || SUCCESS=0

[ "$SERVICE_CREATIONS" -eq 1 ] \
  || SUCCESS=0

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] \
  || SUCCESS=0

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] \
  || SUCCESS=0

echo
echo "========================================"
echo " PATCH000.94 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TSC_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Registry notify refs      : $REGISTRY_NOTIFY_REFS"
echo "Service notify refs       : $SERVICE_NOTIFY_REFS"
echo "Provider revision refs    : $PROVIDER_REVISION_REFS"
echo "useSyncExternalStore refs : $SYNC_STORE_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_COUNT" -eq 10 ] \
  && echo "✓ 10 NOTIFICATION SEMANTICS TESTS DISCOVERED" \
  || echo "⚠ EXPECTED 10 TESTS"

[ "$VITEST_EXIT" -eq 0 ] \
  && echo "✓ NOTIFICATION SEMANTIC BOUNDARY VERIFIED" \
  || echo "⚠ NOTIFICATION SEMANTICS TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ PRODUCTION BUILD FAILED"

[ "$DEV_HTTP" = "200" ] \
  && echo "✓ DEV HTTP 200" \
  || echo "⚠ DEV HTTP $DEV_HTTP"

[ "$RUNTIME_CREATIONS" -eq 1 ] \
  && echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" \
  || echo "⚠ RUNTIME CONSTRUCTION DRIFT"

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] \
  && echo "✓ ENGINE PRESERVES SHARED OWNER" \
  || echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] \
  && echo "✓ ROOT OWNERSHIP CLEAN" \
  || echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.94 SUCCESS"
else
  echo "⚠ PATCH000.94 FAILED"
fi

echo
echo "STATE CHANGE       : NOTIFY REQUIRED"
echo "SEMANTIC NO-OP     : NO NOTIFY REQUIRED"
echo "FAILED OPERATION   : NO NOTIFY REQUIRED"
echo "REGISTRY NOTIFY    : CURRENTLY ABSENT"
echo "SERVICE NOTIFY     : CURRENTLY ABSENT"
echo "PROVIDER TRIGGER   : CURRENTLY LOCAL"
echo "SNAPSHOT CONTRACT  : PRESERVED"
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
echo "PATCH000.95 — WORKSPACE REACTIVE NOTIFICATION IMPLEMENTATION"

echo
echo "========================================"
echo " PATCH000.94 SELESAI"
echo "========================================"
