#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.87 — WORKSPACE REGISTRY MEMBERSHIP STABILITY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00087"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-registry-membership-stability-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

PRE_TSC_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://localhost:5173 \
    2>/dev/null \
    || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] CURRENT MEMBERSHIP CONTRACT AUDIT"

REGISTER_REFS=$(
  grep -c \
    -E '^[[:space:]]*register\(' \
    "$REGISTRY" \
    || true
)

UNREGISTER_REFS=$(
  grep -c \
    -E '^[[:space:]]*unregister\(' \
    "$REGISTRY" \
    || true
)

CLEAR_REFS=$(
  grep -c \
    -E '^[[:space:]]*clear\(' \
    "$REGISTRY" \
    || true
)

ACTIVE_ID_REFS=$(
  grep -c \
    'activeWorkspaceId' \
    "$SERVICE" \
    || true
)

echo "Registry register refs   : $REGISTER_REFS"
echo "Registry unregister refs : $UNREGISTER_REFS"
echo "Registry clear refs      : $CLEAR_REFS"
echo "Service active ID refs   : $ACTIVE_ID_REFS"

echo
echo "[3/9] CURRENT MEMBERSHIP MODEL"

cat <<'MODEL'

WorkspaceRegistry
       │
       ├── register(workspace)
       │       │
       │       ▼
       │   membership +
       │
       ├── unregister(id)
       │       │
       │       ▼
       │   membership -
       │
       └── clear()
               │
               ▼
          membership = 0


WorkspaceService
       │
       ▼
activeWorkspaceId
       │
       ▼
resolved through Registry on read


Questions under verification:

A. Does register() add exactly one
   workspace membership?

B. Does duplicate registration leave
   membership unchanged?

C. Does unregister() remove only the
   requested workspace?

D. Is unregister() of a missing ID
   currently idempotent?

E. Does clear() remove all memberships?

F. If the active workspace is removed,
   does getActive() resolve to null?

G. Does removing another workspace
   preserve active selection?

H. Can a removed ID be registered again?

I. Does re-registering the active ID
   make the existing ID-based selection
   resolve again?

J. Does registry membership mutation
   preserve snapshot immutability?

PATCH000.87 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE MEMBERSHIP CONTRACT HARNESS"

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
  name: string = id,
): Workspace {
  return {
    id,
    name,
    enabled: true,
  }
}

describe(
  "Workspace registry membership stability contract",
  () => {
    it(
      "register adds exactly one workspace membership",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("alpha"),
        )

        expect(
          registry.has("alpha"),
        ).toBe(true)

        expect(
          registry.list(),
        ).toHaveLength(1)
      },
    )

    it(
      "duplicate registration is rejected without changing membership",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace(
            "alpha",
            "Alpha",
          ),
        )

        expect(() => {
          registry.register(
            workspace(
              "alpha",
              "Replacement",
            ),
          )
        }).toThrow(
          "Workspace already registered: alpha",
        )

        const listed =
          registry.list()

        expect(listed)
          .toHaveLength(1)

        expect(listed[0].name)
          .toBe("Alpha")
      },
    )

    it(
      "unregister removes only the requested workspace",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("alpha"),
        )

        registry.register(
          workspace("beta"),
        )

        registry.unregister(
          "alpha",
        )

        expect(
          registry.has("alpha"),
        ).toBe(false)

        expect(
          registry.has("beta"),
        ).toBe(true)

        expect(
          registry.list(),
        ).toHaveLength(1)
      },
    )

    it(
      "unregister of missing workspace is currently idempotent",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("alpha"),
        )

        expect(() => {
          registry.unregister(
            "missing",
          )
        }).not.toThrow()

        expect(
          registry.list(),
        ).toHaveLength(1)

        expect(
          registry.has("alpha"),
        ).toBe(true)
      },
    )

    it(
      "clear removes all workspace memberships",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("alpha"),
        )

        registry.register(
          workspace("beta"),
        )

        registry.clear()

        expect(
          registry.list(),
        ).toEqual([])

        expect(
          registry.has("alpha"),
        ).toBe(false)

        expect(
          registry.has("beta"),
        ).toBe(false)
      },
    )

    it(
      "removing active workspace makes active resolution null",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        registry.register(
          workspace("alpha"),
        )

        service.select(
          "alpha",
        )

        registry.unregister(
          "alpha",
        )

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "removing another workspace preserves active selection",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        registry.register(
          workspace("alpha"),
        )

        registry.register(
          workspace("beta"),
        )

        service.select(
          "alpha",
        )

        registry.unregister(
          "beta",
        )

        const active =
          service.getActive()

        expect(active?.id)
          .toBe("alpha")
      },
    )

    it(
      "removed workspace ID can be registered again",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace(
            "alpha",
            "First",
          ),
        )

        registry.unregister(
          "alpha",
        )

        registry.register(
          workspace(
            "alpha",
            "Second",
          ),
        )

        const current =
          registry.get(
            "alpha",
          )

        expect(current?.name)
          .toBe("Second")

        expect(
          registry.list(),
        ).toHaveLength(1)
      },
    )

    it(
      "re-registering active ID makes existing ID selection resolve again",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        registry.register(
          workspace(
            "alpha",
            "First",
          ),
        )

        service.select(
          "alpha",
        )

        registry.unregister(
          "alpha",
        )

        expect(
          service.getActive(),
        ).toBeNull()

        registry.register(
          workspace(
            "alpha",
            "Second",
          ),
        )

        const active =
          service.getActive()

        expect(active?.id)
          .toBe("alpha")

        expect(active?.name)
          .toBe("Second")
      },
    )

    it(
      "membership mutation preserves frozen snapshot outputs",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("alpha"),
        )

        const first =
          registry.get(
            "alpha",
          )

        expect(first)
          .toBeDefined()

        expect(
          Object.isFrozen(first!),
        ).toBe(true)

        registry.unregister(
          "alpha",
        )

        registry.register(
          workspace(
            "alpha",
            "Replacement",
          ),
        )

        const second =
          registry.get(
            "alpha",
          )

        expect(second)
          .toBeDefined()

        expect(
          Object.isFrozen(second!),
        ).toBe(true)

        expect(second)
          .not.toBe(first)

        expect(first?.name)
          .toBe("alpha")

        expect(second?.name)
          .toBe("Replacement")
      },
    )
  },
)
TS

echo "✓ membership contract harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-registry-membership-stability-contract.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE MEMBERSHIP CONTRACT TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary membership harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/tsc.log" \
    || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://localhost:5173 \
    2>/dev/null \
    || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS=$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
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
    'workspaceRuntimeOwner\.reset' \
    "$ENGINE" \
    || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c \
    -E 'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\(' \
    "$ROOT" \
    || true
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
echo " PATCH000.87 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TSC_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Registry register refs    : $REGISTER_REFS"
echo "Registry unregister refs  : $UNREGISTER_REFS"
echo "Registry clear refs       : $CLEAR_REFS"
echo "Service active ID refs    : $ACTIVE_ID_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_COUNT" -eq 10 ] &&
  echo "✓ 10 MEMBERSHIP TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 10 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ CURRENT MEMBERSHIP CONTRACT VERIFIED" ||
  echo "⚠ MEMBERSHIP CONTRACT TESTS FAILED"

[ "$TSC_EXIT" -eq 0 ] &&
  [ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT FAILED"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$DEV_HTTP" = "200" ] &&
  echo "✓ DEV HTTP 200" ||
  echo "⚠ DEV HTTP $DEV_HTTP"

[ "$RUNTIME_CREATIONS" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" ||
  echo "⚠ RUNTIME CONSTRUCTION COUNT CHANGED"

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] &&
  echo "✓ ENGINE PRESERVES SHARED OWNER" ||
  echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] &&
  echo "✓ ROOT OWNERSHIP CLEAN" ||
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"

PASS=1

[ "$PRE_TSC_EXIT" -eq 0 ] || PASS=0
[ "$PRE_TSC_ERRORS" -eq 0 ] || PASS=0
[ "$LIST_EXIT" -eq 0 ] || PASS=0
[ "$TEST_COUNT" -eq 10 ] || PASS=0
[ "$TEST_EXIT" -eq 0 ] || PASS=0
[ "$TSC_EXIT" -eq 0 ] || PASS=0
[ "$TSC_ERRORS" -eq 0 ] || PASS=0
[ "$BUILD_EXIT" -eq 0 ] || PASS=0
[ "$RUNTIME_CREATIONS" -eq 1 ] || PASS=0
[ "$REGISTRY_CREATIONS" -eq 1 ] || PASS=0
[ "$SERVICE_CREATIONS" -eq 1 ] || PASS=0
[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] || PASS=0
[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] || PASS=0

echo

if [ "$PASS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.87 SUCCESS"
  echo
  echo "REGISTER          : STABLE"
  echo "DUPLICATE         : REJECTED ATOMICALLY"
  echo "UNREGISTER        : STABLE"
  echo "MISSING REMOVE    : IDEMPOTENT"
  echo "CLEAR             : STABLE"
  echo "ACTIVE RESOLUTION : MEMBERSHIP BASED"
  echo "SELECTION STORAGE : ID BASED"
  echo "RE-REGISTER ID    : RESOLVES SELECTION"
  echo "SNAPSHOT FREEZE   : PRESERVED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.87 FAILED"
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
echo "PATCH000.88 — WORKSPACE ACTIVE MEMBERSHIP CONSISTENCY CONTRACT"

echo
echo "========================================"
echo " PATCH000.87 SELESAI"
echo "========================================"
