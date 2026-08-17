#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.81 — WORKSPACE REGISTRY OUTPUT ISOLATION CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00081"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-registry-output-isolation-contract.test.ts"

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
echo "[2/9] CURRENT OUTPUT BOUNDARY AUDIT"

REGISTRY_GET_DIRECT=$(
  grep -c \
    'return this.workspaces.get' \
    "$REGISTRY" \
    2>/dev/null || true
)

REGISTRY_LIST_VALUES=$(
  grep -c \
    'this.workspaces.values()' \
    "$REGISTRY" \
    2>/dev/null || true
)

SERVICE_LIST_REFS=$(
  grep -c \
    'this.registry.list()' \
    "$SERVICE" \
    2>/dev/null || true
)

SERVICE_GET_REFS=$(
  grep -c \
    'this.registry.get' \
    "$SERVICE" \
    2>/dev/null || true
)

echo "Registry direct get refs : $REGISTRY_GET_DIRECT"
echo "Registry values refs     : $REGISTRY_LIST_VALUES"
echo "Service list refs        : $SERVICE_LIST_REFS"
echo "Service get refs         : $SERVICE_GET_REFS"

echo
echo "[3/9] CURRENT OUTPUT MODEL"

cat <<'MODEL'

Registry internal snapshot
          │
          ├── get(id)
          │      │
          │      ▼
          │   Workspace object
          │
          └── list()
                 │
                 ▼
             new ARRAY
                 │
                 ▼
        same Workspace objects

WorkspaceService
          │
          ├── get()
          ├── list()
          ├── getActive()
          └── select()
                 │
                 ▼
        registry Workspace objects

Questions under verification:

A. Does registry.get() expose the
   internal Workspace object?

B. Does registry.list() isolate the
   array but expose internal elements?

C. Can mutation through registry.get()
   alter later registry reads?

D. Can mutation through registry.list()
   alter later registry reads?

E. Does service.get() expose the same
   registry object?

F. Does service.select() expose the same
   registry object?

G. Does service.getActive() expose the
   same selected registry object?

PATCH000.81 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE OUTPUT ISOLATION HARNESS"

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
  WorkspaceRuntime,
} from "../runtime"

function createWorkspace(
  overrides: Partial<Workspace> = {},
): Workspace {
  return {
    id: "workspace-a",
    name: "Workspace A",
    enabled: true,
    ...overrides,
  }
}

describe(
  "Workspace registry output isolation contract",
  () => {
    it(
      "registry get currently exposes internal workspace identity",
      () => {
        const input =
          createWorkspace()

        const registry =
          new WorkspaceRegistry()

        registry.register(input)

        const first =
          registry.get(input.id)

        const second =
          registry.get(input.id)

        expect(first).toBeDefined()
        expect(first).toBe(second)

        // PATCH000.80 input isolation remains intact.
        expect(first).not.toBe(input)
      },
    )

    it(
      "registry list isolates array identity",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          createWorkspace(),
        )

        const first =
          registry.list()

        const second =
          registry.list()

        expect(first).not.toBe(second)
      },
    )

    it(
      "registry list currently exposes internal workspace identities",
      () => {
        const workspace =
          createWorkspace()

        const registry =
          new WorkspaceRegistry()

        registry.register(workspace)

        const fromGet =
          registry.get(workspace.id)

        const fromList =
          registry.list()[0]

        expect(fromGet).toBeDefined()
        expect(fromList).toBeDefined()
        expect(fromList).toBe(fromGet)
      },
    )

    it(
      "mutation through registry get currently alters later registry reads",
      () => {
        const workspace =
          createWorkspace()

        const registry =
          new WorkspaceRegistry()

        registry.register(workspace)

        const exposed =
          registry.get(workspace.id)

        expect(exposed).toBeDefined()

        ;(
          exposed as {
            name: string
          }
        ).name =
          "Mutated Through Get"

        expect(
          registry.get(workspace.id)?.name,
        ).toBe(
          "Mutated Through Get",
        )
      },
    )

    it(
      "mutation through registry list currently alters later registry reads",
      () => {
        const workspace =
          createWorkspace()

        const registry =
          new WorkspaceRegistry()

        registry.register(workspace)

        const exposed =
          registry.list()[0]

        expect(exposed).toBeDefined()

        ;(
          exposed as {
            enabled: boolean
          }
        ).enabled = false

        expect(
          registry.get(workspace.id)?.enabled,
        ).toBe(false)
      },
    )

    it(
      "service get currently exposes registry workspace identity",
      () => {
        const workspace =
          createWorkspace()

        const runtime =
          new WorkspaceRuntime([
            workspace,
          ])

        const registryWorkspace =
          runtime.registry.get(
            workspace.id,
          )

        const serviceWorkspace =
          runtime.service.get(
            workspace.id,
          )

        expect(registryWorkspace).toBeDefined()
        expect(serviceWorkspace).toBe(
          registryWorkspace,
        )
      },
    )

    it(
      "service list currently exposes registry workspace identities",
      () => {
        const workspace =
          createWorkspace()

        const runtime =
          new WorkspaceRuntime([
            workspace,
          ])

        const registryWorkspace =
          runtime.registry.get(
            workspace.id,
          )

        const serviceWorkspace =
          runtime.service.list()[0]

        expect(registryWorkspace).toBeDefined()
        expect(serviceWorkspace).toBe(
          registryWorkspace,
        )
      },
    )

    it(
      "service select currently returns registry workspace identity",
      () => {
        const workspace =
          createWorkspace()

        const runtime =
          new WorkspaceRuntime([
            workspace,
          ])

        const registryWorkspace =
          runtime.registry.get(
            workspace.id,
          )

        const selected =
          runtime.service.select(
            workspace.id,
          )

        expect(selected).toBe(
          registryWorkspace,
        )
      },
    )

    it(
      "service getActive currently returns selected registry workspace identity",
      () => {
        const workspace =
          createWorkspace()

        const runtime =
          new WorkspaceRuntime([
            workspace,
          ])

        const selected =
          runtime.service.select(
            workspace.id,
          )

        const active =
          runtime.service.getActive()

        expect(active).toBe(selected)
        expect(active).toBe(
          runtime.registry.get(
            workspace.id,
          ),
        )
      },
    )

    it(
      "mutation through service output currently changes runtime behavior",
      () => {
        const workspaceA =
          createWorkspace()

        const workspaceB =
          createWorkspace({
            id: "workspace-b",
            name: "Workspace B",
          })

        const runtime =
          new WorkspaceRuntime([
            workspaceA,
            workspaceB,
          ])

        const exposed =
          runtime.service.get(
            workspaceB.id,
          )

        expect(exposed).toBeDefined()

        ;(
          exposed as {
            enabled: boolean
          }
        ).enabled = false

        expect(
          runtime.registry.get(
            workspaceB.id,
          )?.enabled,
        ).toBe(false)

        expect(
          () =>
            runtime.service.select(
              workspaceB.id,
            ),
        ).toThrow(
          "Workspace disabled: workspace-b",
        )
      },
    )
  },
)
TS

echo "✓ output isolation harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1
LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-registry-output-isolation-contract.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[6/9] EXECUTE OUTPUT ISOLATION CONTRACT TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1
VITEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $VITEST_EXIT"

cleanup
trap - EXIT

echo "✓ temporary output isolation harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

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
    'new WorkspaceRuntime\(' \
    src \
    2>/dev/null | \
  grep -v '__tests__' | \
  wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    'new WorkspaceRegistry\(' \
    src \
    2>/dev/null | \
  grep -v '__tests__' | \
  wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    'new WorkspaceService\(' \
    src \
    2>/dev/null | \
  grep -v '__tests__' | \
  wc -l
)

ENGINE_OWNER_RESETS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E \
    'new Workspace(Runtime|Registry|Service|RuntimeOwner)' \
    "$ROOT" \
    2>/dev/null | \
  wc -l
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESETS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.81 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Registry direct get refs  : $REGISTRY_GET_DIRECT"
echo "Registry values refs      : $REGISTRY_LIST_VALUES"
echo "Service list refs         : $SERVICE_LIST_REFS"
echo "Service get refs          : $SERVICE_GET_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESETS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$TESTS_DISCOVERED" -eq 10 ] &&
  echo "✓ 10 OUTPUT ISOLATION TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 10 TESTS"

[ "$VITEST_EXIT" -eq 0 ] &&
  echo "✓ CURRENT OUTPUT CONTRACT VERIFIED" ||
  echo "⚠ OUTPUT CONTRACT TESTS FAILED"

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

[ "$ENGINE_OWNER_RESETS" -eq 0 ] &&
  echo "✓ ENGINE PRESERVES SHARED OWNER" ||
  echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] &&
  echo "✓ ROOT OWNERSHIP CLEAN" ||
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"

SUCCESS=1

[ "$LIST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TESTS_DISCOVERED" -eq 10 ] || SUCCESS=0
[ "$VITEST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TS_ERRORS" -eq 0 ] || SUCCESS=0
[ "$BUILD_EXIT" -eq 0 ] || SUCCESS=0
[ "$RUNTIME_CREATIONS" -eq 1 ] || SUCCESS=0
[ "$REGISTRY_CREATIONS" -eq 1 ] || SUCCESS=0
[ "$SERVICE_CREATIONS" -eq 1 ] || SUCCESS=0
[ "$ENGINE_OWNER_RESETS" -eq 0 ] || SUCCESS=0
[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] || SUCCESS=0

echo

if [ "$SUCCESS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.81 SUCCESS"
  echo
  echo "REGISTRY ARRAY     : ISOLATED"
  echo "REGISTRY ELEMENTS  : CURRENTLY EXPOSED"
  echo "SERVICE GET        : CURRENTLY EXPOSED"
  echo "SERVICE LIST       : CURRENTLY EXPOSED"
  echo "SERVICE SELECT     : CURRENTLY EXPOSED"
  echo "SERVICE ACTIVE     : CURRENTLY EXPOSED"
  echo "RUNTIME INTERNALS  : MUTABLE VIA OUTPUT"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.81 FAILED"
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
echo "PATCH000.82 — WORKSPACE REGISTRY OUTPUT ISOLATION SEMANTICS"

echo
echo "========================================"
echo " PATCH000.81 SELESAI"
echo "========================================"
