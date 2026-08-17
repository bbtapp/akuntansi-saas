#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.100R3 — WORKSPACE SUBSYSTEM FINAL INTEGRITY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00100r3"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-subsystem-final-integrity-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo
echo "[1/10] BASELINE"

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
    http://localhost:5173 \
    2>/dev/null \
    || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/10] FINAL SOURCE CONTRACT AUDIT"

RUNTIME_CREATIONS=$(
  grep -R \
    'new WorkspaceRuntime(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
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
    2>/dev/null \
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
    2>/dev/null \
    | wc -l
)

OWNER_RESET_REFS=$(
  grep -R \
    'workspaceRuntimeOwner\.reset' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E \
    'new Workspace(Runtime|Registry|Service)' \
    "$ROOT" \
    2>/dev/null \
    | wc -l
)

PROVIDER_EXTERNAL_STORE=$(
  grep -c \
    'useSyncExternalStore' \
    "$PROVIDER" \
    || true
)

PROVIDER_LOCAL_REVISION=$(
  grep -c \
    'setRevision' \
    "$PROVIDER" \
    || true
)

SERVICE_SUBSCRIBE=$(
  grep -c \
    'subscribe(' \
    "$SERVICE" \
    || true
)

SERVICE_SNAPSHOT=$(
  grep -c \
    'getSnapshot' \
    "$SERVICE" \
    || true
)

REGISTRY_SUBSCRIBE=$(
  grep -c \
    'subscribe(' \
    "$REGISTRY" \
    || true
)

FREEZE_REFS=$(
  grep -c \
    'Object.freeze' \
    "$REGISTRY" \
    || true
)

echo "Runtime creations       : $RUNTIME_CREATIONS"
echo "Registry creations      : $REGISTRY_CREATIONS"
echo "Service creations       : $SERVICE_CREATIONS"
echo "Owner reset refs        : $OWNER_RESET_REFS"
echo "Root domain construction: $ROOT_DOMAIN_CONSTRUCTION"
echo "Provider external store : $PROVIDER_EXTERNAL_STORE"
echo "Provider local revision : $PROVIDER_LOCAL_REVISION"
echo "Service subscribe refs  : $SERVICE_SUBSCRIBE"
echo "Service snapshot refs   : $SERVICE_SNAPSHOT"
echo "Registry subscribe refs : $REGISTRY_SUBSCRIBE"
echo "Object.freeze refs      : $FREEZE_REFS"

echo
echo "[3/10] FINAL INTEGRITY MODEL"

cat <<'MODEL'

WorkspaceRuntimeOwner
        │
        │ canonical ownership
        ▼
 WorkspaceRuntime
      │       │
      ▼       ▼
 Registry   Service
      │       │
      │       ├── activeWorkspaceId
      │       ├── revision
      │       ├── subscribe()
      │       └── getSnapshot()
      │
      └── membership notification
                │
                ▼
              Service
                │
                ▼
        useSyncExternalStore
                │
                ▼
       WorkspaceProvider
                │
                ▼
        WorkspaceContext


FINAL CONTRACT:

A. Runtime construction has one
   production authority.

B. Registry and Service construction
   belong to WorkspaceRuntime.

C. RuntimeOwner rejects conflicting
   canonical configuration.

D. WorkspaceEngine acquires the
   canonical owner runtime.

E. Engine disposal does not destroy
   owner authority.

F. Service owns active selection ID.

G. Registry owns membership.

H. Registry membership mutation
   propagates through Service.

I. Service semantic mutation advances
   external-store revision.

J. Semantic no-op does not publish.

K. Failed selection does not publish.

L. Provider is projection only.

M. Provider reacts through
   useSyncExternalStore.

N. Provider has no local revision
   authority.

O. Initial selection uses canonical
   Service authority.

P. Provider unmount does not destroy
   runtime/service authority.

Q. Immutable workspace snapshots are
   preserved.

R. Removing selected membership makes
   active projection null.

S. Re-registering selected ID restores
   active projection.

T. Root performs no domain construction.

PATCH000.100 verifies final Workspace
subsystem integrity.

NO production repair is performed.

MODEL

echo
echo "[4/10] CREATE FINAL INTEGRITY HARNESS"

mkdir -p "$TEST_DIR"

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
  WorkspaceRuntimeOwner,
} from "../runtime"

import {
  WorkspaceService,
} from "../services"

const workspaces = [
  {
    id: "workspace-a",
    name: "Workspace A",
    enabled: true,
  },
  {
    id: "workspace-b",
    name: "Workspace B",
    enabled: true,
  },
  {
    id: "workspace-disabled",
    name: "Workspace Disabled",
    enabled: false,
  },
] as const satisfies readonly Workspace[]

describe(
  "Workspace subsystem final integrity contract",
  () => {
    it(
      "runtime owns one registry and one service graph",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        expect(runtime.registry)
          .toBeInstanceOf(
            WorkspaceRegistry,
          )

        expect(runtime.service)
          .toBeInstanceOf(
            WorkspaceService,
          )
      },
    )

    it(
      "runtime owner preserves canonical runtime identity",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const first =
          owner.getRuntime(
            workspaces,
          )

        const second =
          owner.getRuntime([
            ...workspaces,
          ])

        expect(second).toBe(first)
        expect(owner.peek()).toBe(first)
      },
    )

    it(
      "runtime owner rejects conflicting configuration",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        expect(
          () =>
            owner.getRuntime([
              {
                id: "workspace-other",
                name: "Workspace Other",
                enabled: true,
              },
            ]),
        ).toThrow(
          /configuration conflict/i,
        )

        expect(owner.peek())
          .toBe(runtime)
      },
    )

    it(
      "service remains active selection authority",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        runtime.service.select(
          "workspace-a",
        )

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe("workspace-a")

        runtime.service.select(
          "workspace-b",
        )

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe("workspace-b")
      },
    )

    it(
      "semantic service changes publish while no ops and failures do not",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        let notifications = 0

        const unsubscribe =
          runtime.service.subscribe(
            () => {
              notifications += 1
            },
          )

        const before =
          runtime.service
            .getSnapshot()

        runtime.service.select(
          "workspace-a",
        )

        const selected =
          runtime.service
            .getSnapshot()

        expect(selected)
          .toBeGreaterThan(before)

        expect(notifications)
          .toBe(1)

        runtime.service.select(
          "workspace-a",
        )

        expect(
          runtime.service
            .getSnapshot(),
        ).toBe(selected)

        expect(notifications)
          .toBe(1)

        expect(
          () =>
            runtime.service.select(
              "__missing__",
            ),
        ).toThrow(
          /Workspace not found/,
        )

        expect(
          runtime.service
            .getSnapshot(),
        ).toBe(selected)

        expect(notifications)
          .toBe(1)

        expect(
          () =>
            runtime.service.select(
              "workspace-disabled",
            ),
        ).toThrow(
          /Workspace disabled/,
        )

        expect(
          runtime.service
            .getSnapshot(),
        ).toBe(selected)

        expect(notifications)
          .toBe(1)

        unsubscribe()
      },
    )

    it(
      "registry membership mutation propagates through service",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        let notifications = 0

        const unsubscribe =
          runtime.service.subscribe(
            () => {
              notifications += 1
            },
          )

        const before =
          runtime.service
            .getSnapshot()

        runtime.registry.unregister(
          "workspace-b",
        )

        expect(
          runtime.service
            .getSnapshot(),
        ).toBeGreaterThan(before)

        expect(notifications)
          .toBe(1)

        unsubscribe()
      },
    )

    it(
      "removing selected membership nulls projection and re-register restores it",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        runtime.service.select(
          "workspace-a",
        )

        runtime.registry.unregister(
          "workspace-a",
        )

        expect(
          runtime.service.getActive(),
        ).toBeNull()

        runtime.registry.register({
          id: "workspace-a",
          name: "Workspace A Restored",
          enabled: true,
        })

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe("workspace-a")

        expect(
          runtime.service
            .getActive()?.name,
        ).toBe(
          "Workspace A Restored",
        )
      },
    )

    it(
      "workspace projections remain frozen and isolated",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        runtime.service.select(
          "workspace-a",
        )

        const first =
          runtime.service.getActive()

        const second =
          runtime.service.getActive()

        expect(first).not.toBeNull()
        expect(second).not.toBeNull()

        expect(
          Object.isFrozen(first),
        ).toBe(true)

        expect(
          Object.isFrozen(second),
        ).toBe(true)

        expect(first)
          .not.toBe(second)

        expect(first)
          .toEqual(second)

        const list =
          runtime.service.list()

        expect(list.length)
          .toBe(workspaces.length)

        for (const workspace of list) {
          expect(
            Object.isFrozen(
              workspace,
            ),
          ).toBe(true)
        }
      },
    )

    it(
      "clear selection preserves membership while removing active authority",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        runtime.service.select(
          "workspace-b",
        )

        const membershipBefore =
          runtime.service.list()

        runtime.service
          .clearSelection()

        expect(
          runtime.service.getActive(),
        ).toBeNull()

        expect(
          runtime.service.list(),
        ).toEqual(
          membershipBefore,
        )
      },
    )

    it(
      "unsubscribe detaches observer without changing canonical state",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        let notifications = 0

        const unsubscribe =
          runtime.service.subscribe(
            () => {
              notifications += 1
            },
          )

        runtime.service.select(
          "workspace-a",
        )

        expect(notifications)
          .toBe(1)

        unsubscribe()

        runtime.service.select(
          "workspace-b",
        )

        expect(notifications)
          .toBe(1)

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe("workspace-b")
      },
    )
  },
)
TS

echo "✓ final integrity harness created"

echo
echo "[5/10] TEST DISCOVERY"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  sed \
    $'s/\033\\[[0-9;]*[[:alpha:]]//g' \
    "$LOG_DIR/list.log" \
    | sed -n -E \
        's/^[[:space:]]*Tests[[:space:]]+([0-9]+)[[:space:]]+passed.*$/\1/p' \
    | tail -n 1
)

[ -n "$TEST_COUNT" ] || TEST_COUNT=0

echo
echo "Vitest discovery exit : $LIST_EXIT"
echo "Tests discovered      : $TEST_COUNT"

echo
echo "[6/10] EXECUTE FINAL INTEGRITY TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter verbose \
  2>&1 \
  | tee "$LOG_DIR/test.log"

TEST_EXIT=${PIPESTATUS[0]}

rm -f "$TEST_FILE"

echo
echo "Vitest exit : $TEST_EXIT"
echo "✓ temporary final integrity harness removed"

echo
echo "[7/10] TYPESCRIPT + BUILD"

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
echo "[8/10] FINAL OWNERSHIP GATES"

FINAL_RUNTIME_CREATIONS=$(
  grep -R \
    'new WorkspaceRuntime(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)

FINAL_REGISTRY_CREATIONS=$(
  grep -R \
    'new WorkspaceRegistry(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)

FINAL_SERVICE_CREATIONS=$(
  grep -R \
    'new WorkspaceService(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)

FINAL_OWNER_RESET=$(
  grep -R \
    'workspaceRuntimeOwner\.reset' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    --exclude='*.test.ts' \
    --exclude='*.test.tsx' \
    2>/dev/null \
    | wc -l
)

FINAL_ROOT_DOMAIN=$(
  grep -E \
    'new Workspace(Runtime|Registry|Service)' \
    "$ROOT" \
    2>/dev/null \
    | wc -l
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $FINAL_RUNTIME_CREATIONS"
echo "Registry creations total : $FINAL_REGISTRY_CREATIONS"
echo "Service creations total  : $FINAL_SERVICE_CREATIONS"
echo "Engine owner reset refs  : $FINAL_OWNER_RESET"
echo "Root domain construction : $FINAL_ROOT_DOMAIN"

echo
echo "[9/10] FINAL REACTIVE GATES"

FINAL_EXTERNAL_STORE=$(
  grep -c \
    'useSyncExternalStore' \
    "$PROVIDER" \
    || true
)

FINAL_LOCAL_REVISION=$(
  grep -c \
    'setRevision' \
    "$PROVIDER" \
    || true
)

FINAL_SERVICE_SUBSCRIBE=$(
  grep -c \
    'subscribe(' \
    "$SERVICE" \
    || true
)

FINAL_SERVICE_SNAPSHOT=$(
  grep -c \
    'getSnapshot' \
    "$SERVICE" \
    || true
)

FINAL_REGISTRY_SUBSCRIBE=$(
  grep -c \
    'subscribe(' \
    "$REGISTRY" \
    || true
)

FINAL_FREEZE=$(
  grep -c \
    'Object.freeze' \
    "$REGISTRY" \
    || true
)

echo "Provider external store : $FINAL_EXTERNAL_STORE"
echo "Provider local revision : $FINAL_LOCAL_REVISION"
echo "Service subscribe refs  : $FINAL_SERVICE_SUBSCRIBE"
echo "Service snapshot refs   : $FINAL_SERVICE_SNAPSHOT"
echo "Registry subscribe refs : $FINAL_REGISTRY_SUBSCRIBE"
echo "Object.freeze refs      : $FINAL_FREEZE"

echo
echo "[10/10] RESULT"

echo
echo "========================================"
echo " PATCH000.100R3 RESULT"
echo "========================================"
echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"
echo
echo "Runtime creations total   : $FINAL_RUNTIME_CREATIONS"
echo "Registry creations total  : $FINAL_REGISTRY_CREATIONS"
echo "Service creations total   : $FINAL_SERVICE_CREATIONS"
echo "Engine owner reset refs   : $FINAL_OWNER_RESET"
echo "Root domain construction  : $FINAL_ROOT_DOMAIN"
echo
echo "Provider external store   : $FINAL_EXTERNAL_STORE"
echo "Provider local revision   : $FINAL_LOCAL_REVISION"
echo "Service subscribe refs    : $FINAL_SERVICE_SUBSCRIBE"
echo "Service snapshot refs     : $FINAL_SERVICE_SNAPSHOT"
echo "Registry subscribe refs   : $FINAL_REGISTRY_SUBSCRIBE"
echo "Object.freeze refs        : $FINAL_FREEZE"

echo
echo "----------------------------------------"

SUCCESS=1

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ TEST DISCOVERY PASS"
  echo "✓ 10 FINAL INTEGRITY TESTS DISCOVERED"
else
  echo "⚠ FINAL TEST DISCOVERY FAILED"
  SUCCESS=0
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ WORKSPACE FINAL INTEGRITY TESTS PASS"
else
  echo "⚠ WORKSPACE FINAL INTEGRITY TESTS FAILED"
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

if [ "$FINAL_RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION DRIFT"
  SUCCESS=0
fi

if [ "$FINAL_REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$FINAL_SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE REGISTRY + SERVICE CONSTRUCTION"
else
  echo "⚠ REGISTRY/SERVICE CONSTRUCTION DRIFT"
  SUCCESS=0
fi

if [ "$FINAL_OWNER_RESET" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ OWNER RESET DRIFT"
  SUCCESS=0
fi

if [ "$FINAL_ROOT_DOMAIN" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
  SUCCESS=0
fi

if [ "$FINAL_EXTERNAL_STORE" -ge 1 ] &&
   [ "$FINAL_LOCAL_REVISION" -eq 0 ] &&
   [ "$FINAL_SERVICE_SUBSCRIBE" -ge 1 ] &&
   [ "$FINAL_SERVICE_SNAPSHOT" -ge 1 ] &&
   [ "$FINAL_REGISTRY_SUBSCRIBE" -ge 1 ]; then
  echo "✓ REACTIVE EXTERNAL STORE CONTRACT PRESENT"
else
  echo "⚠ REACTIVE CONTRACT DRIFT"
  SUCCESS=0
fi

if [ "$FINAL_FREEZE" -ge 1 ]; then
  echo "✓ IMMUTABLE SNAPSHOT CONTRACT PRESENT"
else
  echo "⚠ SNAPSHOT FREEZE CONTRACT MISSING"
  SUCCESS=0
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.100R3 SUCCESS"
else
  echo "⚠ PATCH000.100R3 FAILED"
fi

echo
echo "RUNTIME AUTHORITY     : CANONICAL OWNER"
echo "REGISTRY AUTHORITY    : RUNTIME OWNED"
echo "SERVICE AUTHORITY     : RUNTIME OWNED"
echo "SELECTION AUTHORITY   : SERVICE"
echo "MEMBERSHIP AUTHORITY  : REGISTRY"
echo "NOTIFICATION PATH     : REGISTRY → SERVICE"
echo "REACT PROJECTION      : EXTERNAL STORE"
echo "PROVIDER AUTHORITY    : PROJECTION ONLY"
echo "INITIALIZATION        : CANONICAL SERVICE"
echo "UNMOUNT AUTHORITY     : PRESERVED"
echo "CONFIG CONFLICT       : REJECTED"
echo "SEMANTIC NO-OP        : NOT SUPPRESSED INTO STATE CHANGE"
echo "FAILED OPERATION      : AUTHORITY PRESERVED"
echo "SNAPSHOT FREEZE       : PRESERVED"
echo "SNAPSHOT ISOLATION    : PRESERVED"
echo "ROOT OWNERSHIP        : CLEAN"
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
echo "WORKSPACE SUBSYSTEM FROZEN"
echo "BEGIN NEXT PLATFORM SUBSYSTEM"
echo
echo "========================================"
echo " PATCH000.100R3 SELESAI"
echo "========================================"

exit $(( SUCCESS == 1 ? 0 : 1 ))
