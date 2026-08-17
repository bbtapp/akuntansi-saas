#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.79R — WORKSPACE RUNTIME DATA ISOLATION CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00079"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-runtime-data-isolation-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

cleanup() {
  rm -f "$TEST_FILE"
}

trap cleanup EXIT

echo
echo "[1/9] BASELINE"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/pre-tsc.log" 2>&1 || true

PRE_TS_ERRORS="$(
  grep -c "error TS" "$LOG_DIR/pre-tsc.log" || true
)"

DEV_HTTP="$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] CURRENT DATA BOUNDARY AUDIT"

REGISTER_DIRECT="$(
  grep -Ec \
    'registry\.register\(workspace\)' \
    "$RUNTIME" || true
)"

REGISTRY_SET_DIRECT="$(
  grep -Ec \
    'this\.workspaces\.set' \
    "$REGISTRY" || true
)"

REGISTRY_CLONE_REFS="$(
  grep -Ec \
    '\{\.\.\.workspace\}' \
    "$REGISTRY" || true
)"

SERVICE_LIST_REFS="$(
  grep -Ec \
    'registry\.list\(' \
    "$SERVICE" || true
)"

SERVICE_GET_REFS="$(
  grep -Ec \
    'registry\.get\(' \
    "$SERVICE" || true
)"

echo "Runtime direct register : $REGISTER_DIRECT"
echo "Registry set refs        : $REGISTRY_SET_DIRECT"
echo "Registry clone refs      : $REGISTRY_CLONE_REFS"
echo "Service list refs        : $SERVICE_LIST_REFS"
echo "Service get refs         : $SERVICE_GET_REFS"

echo
echo "[3/9] CURRENT DATA MODEL"

cat <<'MODEL'

caller object
     │
     ▼
WorkspaceRuntime
     │
     ▼
WorkspaceRegistry.register
     │
     ▼
Map<WorkspaceId, Workspace>
     │
     ▼
WorkspaceService
     │
     ├── list()
     ├── get()
     ├── getActive()
     └── select()

Questions under verification:

A. Does Registry retain caller object identity?

B. Can mutation of caller object after
   construction alter runtime data?

C. Does caller ARRAY membership mutation
   alter runtime registry membership?

D. Do service reads expose the same
   Workspace object stored by Registry?

E. Can mutation through a returned service
   Workspace alter later runtime reads?

PATCH000.79 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE DATA ISOLATION CONTRACT HARNESS"

cat > "$TEST_FILE" <<'TEST'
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
  WorkspaceRuntimeOwner,
} from "../runtime"

function createWorkspaces(): Workspace[] {
  return [
    {
      id: "alpha",
      name: "Alpha",
      enabled: true,
    },
    {
      id: "beta",
      name: "Beta",
      enabled: true,
    },
  ]
}

let owner:
  WorkspaceRuntimeOwner | null = null

afterEach(() => {
  owner?.reset()
  owner = null
})

describe(
  "Workspace runtime data isolation contract",
  () => {
    it(
      "runtime registry currently retains caller workspace object identity",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        expect(
          runtime.registry.get("alpha"),
        ).toBe(workspaces[0])
      },
    )

    it(
      "caller workspace name mutation currently changes runtime data",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        workspaces[0]!.name =
          "Mutated Alpha"

        expect(
          runtime.service.get("alpha")?.name,
        ).toBe("Mutated Alpha")
      },
    )

    it(
      "caller workspace enabled mutation currently changes runtime behavior",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        workspaces[0]!.enabled =
          false

        expect(
          () =>
            runtime.service.select(
              "alpha",
            ),
        ).toThrow(
          "Workspace disabled: alpha",
        )
      },
    )

    it(
      "caller array append does not alter runtime registry membership",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        workspaces.push({
          id: "gamma",
          name: "Gamma",
          enabled: true,
        })

        expect(
          runtime.service.get("gamma"),
        ).toBeUndefined()

        expect(
          runtime.service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "caller array removal does not alter runtime registry membership",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        workspaces.splice(0, 1)

        expect(
          runtime.service.get("alpha"),
        ).toBeDefined()

        expect(
          runtime.service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "service get currently exposes registry workspace identity",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        expect(
          runtime.service.get("alpha"),
        ).toBe(
          runtime.registry.get("alpha"),
        )
      },
    )

    it(
      "service list currently exposes registry workspace identities",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        const listed =
          runtime.service.list()

        expect(
          listed[0],
        ).toBe(
          runtime.registry.get("alpha"),
        )

        expect(
          listed[1],
        ).toBe(
          runtime.registry.get("beta"),
        )
      },
    )

    it(
      "mutation through service get currently alters later runtime reads",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        const workspace =
          runtime.service.get(
            "alpha",
          )

        expect(workspace).toBeDefined()

        ;(
          workspace as {
            name: string
          }
        ).name =
          "Changed Through Service"

        expect(
          runtime.service.get("alpha")?.name,
        ).toBe(
          "Changed Through Service",
        )
      },
    )

    it(
      "mutation through service list currently alters registry data",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        const listed =
          runtime.service.list()

        ;(
          listed[0] as {
            enabled: boolean
          }
        ).enabled =
          false

        expect(
          runtime.registry.get(
            "alpha",
          )?.enabled,
        ).toBe(false)
      },
    )

    it(
      "owner identity snapshot remains isolated while runtime data mutates",
      () => {
        const workspaces =
          createWorkspaces()

        const equivalent =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        workspaces[0]!.name =
          "Runtime Mutation"

        expect(
          owner.getRuntime(
            equivalent,
          ),
        ).toBe(runtime)

        expect(
          runtime.service.get(
            "alpha",
          )?.name,
        ).toBe(
          "Runtime Mutation",
        )
      },
    )
  },
)
TEST

echo "✓ data isolation harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

DISCOVERED="$(
  grep -c \
    'workspace-runtime-data-isolation-contract.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"

echo
echo "[6/9] EXECUTE DATA ISOLATION CONTRACT TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"

cleanup
trap - EXIT

echo "✓ temporary data isolation harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1 || true

TS_ERRORS="$(
  grep -c "error TS" "$LOG_DIR/tsc.log" || true
)"

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP_FINAL="$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP_FINAL" ] ||
  DEV_HTTP_FINAL="000"

RUNTIME_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
    2>/dev/null |
  grep -v '__tests__' |
  wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src \
    2>/dev/null |
  grep -v '__tests__' |
  wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src \
    2>/dev/null |
  grep -v '__tests__' |
  wc -l
)"

ENGINE_RESET_REFS="$(
  grep -Ec \
    'workspaceRuntimeOwner\.reset\(' \
    "$ENGINE" || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -Ec \
    'new Workspace(Runtime|Registry|Service)|workspaceRuntimeOwner\.getRuntime' \
    "$ROOT" || true
)"

echo "Dev HTTP status          : $DEV_HTTP_FINAL"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.79R RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_FINAL"

echo
echo "Runtime direct register   : $REGISTER_DIRECT"
echo "Registry set refs         : $REGISTRY_SET_DIRECT"
echo "Registry clone refs       : $REGISTRY_CLONE_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$DISCOVERED" -eq 10 ]; then
  echo "✓ 10 DATA ISOLATION TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS, FOUND $DISCOVERED"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ CURRENT DATA ISOLATION CONTRACT VERIFIED"
else
  echo "⚠ DATA ISOLATION CONTRACT TESTS FAILED"
fi

if [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS: $TS_ERRORS"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP_FINAL" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP_FINAL"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION PATH COUNT: $RUNTIME_CREATIONS"
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
fi

echo
if \
  [ "$LIST_EXIT" -eq 0 ] &&
  [ "$DISCOVERED" -eq 10 ] &&
  [ "$TEST_EXIT" -eq 0 ] &&
  [ "$TS_ERRORS" -eq 0 ] &&
  [ "$BUILD_EXIT" -eq 0 ] &&
  [ "$RUNTIME_CREATIONS" -eq 1 ] &&
  [ "$ENGINE_RESET_REFS" -eq 0 ] &&
  [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]
then
  echo "========================================"
  echo "✓ PATCH000.79R SUCCESS"
  echo
  echo "CALLER ARRAY       : ISOLATED"
  echo "CALLER OBJECT      : CURRENTLY SHARED"
  echo "REGISTRY OBJECT    : CURRENTLY EXPOSED"
  echo "SERVICE READS      : CURRENTLY EXPOSED"
  echo "IDENTITY SNAPSHOT  : ISOLATED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.79R FAILED"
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
echo "PATCH000.80 — WORKSPACE REGISTRY INPUT ISOLATION SEMANTICS"

echo
echo "========================================"
echo " PATCH000.79R SELESAI"
echo "========================================"
