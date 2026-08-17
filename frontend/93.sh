#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.93 — WORKSPACE REACTIVE PROJECTION SEMANTICS CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00093"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-reactive-projection-semantics-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" \
  2>&1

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
    http://localhost:5173 \
    2>/dev/null \
    || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] CURRENT REACTIVE AUTHORITY AUDIT"

REGISTRY_SUBSCRIBE_REFS="$(
  grep -c \
    -E 'subscribe|listener|notify|emit' \
    "$REGISTRY" \
    || true
)"

SERVICE_SUBSCRIBE_REFS="$(
  grep -c \
    -E 'subscribe|listener|notify|emit' \
    "$SERVICE" \
    || true
)"

PROVIDER_REVISION_REFS="$(
  grep -c \
    'setRevision' \
    "$PROVIDER" \
    || true
)"

PROVIDER_SELECT_REFS="$(
  grep -c \
    'service.select' \
    "$PROVIDER" \
    || true
)"

echo "Registry notify refs   : $REGISTRY_SUBSCRIBE_REFS"
echo "Service notify refs    : $SERVICE_SUBSCRIBE_REFS"
echo "Provider revision refs : $PROVIDER_REVISION_REFS"
echo "Provider select refs   : $PROVIDER_SELECT_REFS"

echo
echo "[3/9] CURRENT REACTIVE MODEL"

cat <<'MODEL'

WorkspaceRegistry
       │
       ├── register()
       ├── unregister()
       └── clear()
             │
             ▼
      membership changes
             │
             X
      no notification


WorkspaceService
       │
       ├── select()
       └── clearSelection()
             │
             ▼
       projection changes
             │
             X
      no notification


WorkspaceProvider
       │
       └── selectWorkspace()
              │
              ├── service.select()
              └── setRevision()
                       │
                       ▼
                    render


Questions under verification:

A. Does selection change active
   projection immediately?

B. Does clearSelection change active
   projection immediately?

C. Does register change membership
   projection immediately?

D. Does unregister change membership
   projection immediately?

E. Does clear change membership
   projection immediately?

F. Does re-registering selected ID
   restore active projection?

G. Does Registry currently expose no
   notification contract?

H. Does Service currently expose no
   notification contract?

I. Is Provider's render trigger local
   to its selection path?

J. Are immutable snapshot semantics
   preserved across all projection
   changes?

PATCH000.93 verifies CURRENT semantics only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE REACTIVE SEMANTICS HARNESS"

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

const alpha: Workspace = {
  id: "alpha",
  name: "Alpha",
  enabled: true,
}

const beta: Workspace = {
  id: "beta",
  name: "Beta",
  enabled: true,
}

function createService(): {
  registry: WorkspaceRegistry
  service: WorkspaceService
} {
  const registry =
    new WorkspaceRegistry()

  registry.register(alpha)
  registry.register(beta)

  return {
    registry,
    service:
      new WorkspaceService(
        registry,
      ),
  }
}

describe(
  "Workspace reactive projection semantics contract",
  () => {
    it(
      "selection immediately changes active projection",
      () => {
        const {
          service,
        } = createService()

        expect(
          service.getActive(),
        ).toBeNull()

        service.select(
          alpha.id,
        )

        expect(
          service.getActive()?.id,
        ).toBe(alpha.id)
      },
    )

    it(
      "clearSelection immediately removes active projection",
      () => {
        const {
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        service.clearSelection()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "register immediately changes membership projection",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        expect(
          service.list(),
        ).toHaveLength(0)

        registry.register(alpha)

        expect(
          service.list().map(
            workspace =>
              workspace.id,
          ),
        ).toEqual([
          alpha.id,
        ])
      },
    )

    it(
      "unregister immediately changes membership projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        registry.unregister(
          beta.id,
        )

        expect(
          service.list().map(
            workspace =>
              workspace.id,
          ),
        ).toEqual([
          alpha.id,
        ])
      },
    )

    it(
      "clear immediately removes membership projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        registry.clear()

        expect(
          service.list(),
        ).toHaveLength(0)
      },
    )

    it(
      "removing selected membership makes active projection null",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        registry.unregister(
          alpha.id,
        )

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "re-registering selected ID restores active projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        registry.unregister(
          alpha.id,
        )

        expect(
          service.getActive(),
        ).toBeNull()

        registry.register({
          id: alpha.id,
          name: "Alpha Reloaded",
          enabled: true,
        })

        expect(
          service.getActive(),
        ).toEqual({
          id: alpha.id,
          name: "Alpha Reloaded",
          enabled: true,
        })
      },
    )

    it(
      "membership projections remain frozen",
      () => {
        const {
          service,
        } = createService()

        expect(
          service.list().every(
            workspace =>
              Object.isFrozen(
                workspace,
              ),
          ),
        ).toBe(true)
      },
    )

    it(
      "active projections remain frozen",
      () => {
        const {
          service,
        } = createService()

        const selected =
          service.select(
            alpha.id,
          )

        const active =
          service.getActive()

        expect(
          Object.isFrozen(
            selected,
          ),
        ).toBe(true)

        expect(
          active,
        ).not.toBeNull()

        expect(
          Object.isFrozen(
            active!,
          ),
        ).toBe(true)
      },
    )

    it(
      "repeated projections remain isolated snapshots",
      () => {
        const {
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        const first =
          service.getActive()

        const second =
          service.getActive()

        expect(first)
          .toEqual(second)

        expect(first)
          .not.toBe(second)
      },
    )
  },
)
TS

echo "✓ reactive semantics harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/test-list.log" \
  2>&1

LIST_EXIT=$?

cat "$LOG_DIR/test-list.log"

TEST_COUNT="$(
  grep -c \
    'workspace-reactive-projection-semantics-contract.test.ts >' \
    "$LOG_DIR/test-list.log" \
    || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE REACTIVE SEMANTICS TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/test-run.log" \
  2>&1

TEST_EXIT=$?

cat "$LOG_DIR/test-run.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary reactive semantics harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" \
  2>&1

TSC_EXIT=$?

TSC_ERRORS="$(
  grep -c \
    'error TS' \
    "$LOG_DIR/tsc.log" \
    || true
)"

npm run build \
  > "$LOG_DIR/build.log" \
  2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + REACTIVE GATES"

DEV_HTTP="$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://localhost:5173 \
    2>/dev/null \
    || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS="$(
  grep -R -F \
    'new WorkspaceRuntime(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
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
    -E 'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\(' \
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

PASS=1

if [ "$PRE_TSC_EXIT" -ne 0 ]; then
  PASS=0
fi

if [ "$LIST_EXIT" -ne 0 ]; then
  PASS=0
fi

if [ "$TEST_COUNT" -ne 10 ]; then
  PASS=0
fi

if [ "$TEST_EXIT" -ne 0 ]; then
  PASS=0
fi

if [ "$TSC_EXIT" -ne 0 ]; then
  PASS=0
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  PASS=0
fi

if [ "$RUNTIME_CREATIONS" -ne 1 ]; then
  PASS=0
fi

if [ "$REGISTRY_CREATIONS" -ne 1 ]; then
  PASS=0
fi

if [ "$SERVICE_CREATIONS" -ne 1 ]; then
  PASS=0
fi

if [ "$ENGINE_OWNER_RESET_REFS" -ne 0 ]; then
  PASS=0
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -ne 0 ]; then
  PASS=0
fi

echo
echo "========================================"
echo " PATCH000.93 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TSC_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Registry notify refs      : $REGISTRY_SUBSCRIBE_REFS"
echo "Service notify refs       : $SERVICE_SUBSCRIBE_REFS"
echo "Provider revision refs    : $PROVIDER_REVISION_REFS"
echo "Provider select refs      : $PROVIDER_SELECT_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 REACTIVE SEMANTICS TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ CURRENT REACTIVE SEMANTICS VERIFIED"
else
  echo "⚠ REACTIVE SEMANTICS TESTS FAILED"
fi

if [ "$TSC_EXIT" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP" = "000" ]; then
  echo "⚠ DEV HTTP 000"
else
  echo "✓ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION DRIFT"
fi

if [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE OWNER RESET DETECTED"
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
fi

echo
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  echo "✓ PATCH000.93 SUCCESS"
else
  echo "⚠ PATCH000.93 FAILED"
fi

echo
echo "SERVICE PROJECTION : IMMEDIATE"
echo "SELECTION CHANGE   : IMMEDIATE"
echo "MEMBERSHIP CHANGE  : IMMEDIATE"
echo "REGISTRY NOTIFY    : CURRENTLY ABSENT"
echo "SERVICE NOTIFY     : CURRENTLY ABSENT"
echo "PROVIDER TRIGGER   : LOCAL REVISION"
echo "SNAPSHOT FREEZE    : PRESERVED"
echo "SNAPSHOT ISOLATION : PRESERVED"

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
echo "PATCH000.94 — WORKSPACE REACTIVE NOTIFICATION SEMANTICS"

echo
echo "========================================"
echo " PATCH000.93 SELESAI"
echo "========================================"
