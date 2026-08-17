#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.88 — WORKSPACE ACTIVE MEMBERSHIP CONSISTENCY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00088"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-active-membership-consistency-contract.test.ts"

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
    2>/dev/null || true
)

DEV_HTTP_STATUS=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)

if [ -z "$DEV_HTTP_STATUS" ]; then
  DEV_HTTP_STATUS="000"
fi

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP_STATUS"

echo
echo "[2/9] ACTIVE MEMBERSHIP CONTRACT AUDIT"

ACTIVE_ID_REFS=$(
  grep -c \
    'activeWorkspaceId' \
    "$SERVICE" \
    2>/dev/null || true
)

REGISTRY_GET_REFS=$(
  grep -c \
    'this\.workspaces\.get' \
    "$REGISTRY" \
    2>/dev/null || true
)

REGISTRY_DELETE_REFS=$(
  grep -c \
    'this\.workspaces\.delete' \
    "$REGISTRY" \
    2>/dev/null || true
)

REGISTRY_CLEAR_REFS=$(
  grep -c \
    'this\.workspaces\.clear' \
    "$REGISTRY" \
    2>/dev/null || true
)

FREEZE_REFS=$(
  grep -c \
    'Object\.freeze' \
    "$REGISTRY" \
    2>/dev/null || true
)

echo "Service active ID refs : $ACTIVE_ID_REFS"
echo "Registry get refs       : $REGISTRY_GET_REFS"
echo "Registry delete refs    : $REGISTRY_DELETE_REFS"
echo "Registry clear refs     : $REGISTRY_CLEAR_REFS"
echo "Object.freeze refs      : $FREEZE_REFS"

echo
echo "[3/9] CURRENT CONSISTENCY MODEL"

cat <<'MODEL'

WorkspaceService
       │
       ▼
activeWorkspaceId
       │
       │ getActive()
       ▼
WorkspaceRegistry.get(id)
       │
       ├── member exists
       │      ▼
       │   Workspace snapshot
       │
       └── member missing
              ▼
             null


Membership operations:

 unregister(activeId)
       │
       ▼
 activeWorkspaceId remains stored
       │
       ▼
 getActive() resolves null


 re-register(activeId)
       │
       ▼
 same stored selection ID
       │
       ▼
 getActive() resolves workspace again


Questions under verification:

A. Does selecting a member establish
   active membership resolution?

B. Does removing the active member make
   getActive() resolve null?

C. Does removing another member preserve
   active resolution?

D. Does clear() make active resolution
   null without requiring selection reset?

E. Can re-registering the active ID make
   the existing ID selection resolve again?

F. Does failed selection preserve the
   previous valid active selection?

G. Does disabled selection preserve the
   previous valid active selection?

H. Does clearSelection() explicitly remove
   selection resolution?

I. Are active outputs still frozen?

J. Do membership transitions preserve
   isolated immutable snapshots?

PATCH000.88 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE ACTIVE MEMBERSHIP HARNESS"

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

const disabled: Workspace = {
  id: "disabled",
  name: "Disabled",
  enabled: false,
}

function createService(): {
  registry: WorkspaceRegistry
  service: WorkspaceService
} {
  const registry =
    new WorkspaceRegistry()

  registry.register(alpha)
  registry.register(beta)
  registry.register(disabled)

  return {
    registry,
    service:
      new WorkspaceService(
        registry,
      ),
  }
}

describe(
  "Workspace active membership consistency contract",
  () => {
    it(
      "selecting a registered workspace establishes active membership resolution",
      () => {
        const {
          service,
        } = createService()

        const selected =
          service.select(
            alpha.id,
          )

        expect(selected.id)
          .toBe(alpha.id)

        expect(
          service.getActive()?.id,
        ).toBe(alpha.id)
      },
    )

    it(
      "removing active workspace makes active resolution null",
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
      "removing another workspace preserves active resolution",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        registry.unregister(
          beta.id,
        )

        expect(
          service.getActive()?.id,
        ).toBe(alpha.id)
      },
    )

    it(
      "clearing membership makes active resolution null",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        registry.clear()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "re-registering active ID restores existing ID based selection resolution",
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
          name: "Alpha Re-registered",
          enabled: true,
        })

        const active =
          service.getActive()

        expect(active).not.toBeNull()

        expect(active?.id)
          .toBe(alpha.id)

        expect(active?.name)
          .toBe(
            "Alpha Re-registered",
          )
      },
    )

    it(
      "failed missing selection preserves previous active workspace",
      () => {
        const {
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        expect(() =>
          service.select(
            "missing",
          ),
        ).toThrow(
          "Workspace not found: missing",
        )

        expect(
          service.getActive()?.id,
        ).toBe(alpha.id)
      },
    )

    it(
      "failed disabled selection preserves previous active workspace",
      () => {
        const {
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        expect(() =>
          service.select(
            disabled.id,
          ),
        ).toThrow(
          `Workspace disabled: ${disabled.id}`,
        )

        expect(
          service.getActive()?.id,
        ).toBe(alpha.id)
      },
    )

    it(
      "clearSelection explicitly removes active resolution",
      () => {
        const {
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        expect(
          service.getActive()?.id,
        ).toBe(alpha.id)

        service.clearSelection()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "active workspace output remains frozen",
      () => {
        const {
          service,
        } = createService()

        service.select(
          alpha.id,
        )

        const active =
          service.getActive()

        expect(active).not.toBeNull()

        expect(
          Object.isFrozen(
            active,
          ),
        ).toBe(true)
      },
    )

    it(
      "membership transitions preserve immutable isolated active snapshots",
      () => {
        const {
          registry,
          service,
        } = createService()

        const selected =
          service.select(
            alpha.id,
          )

        const firstActive =
          service.getActive()

        expect(firstActive)
          .not.toBeNull()

        expect(firstActive)
          .not.toBe(selected)

        expect(
          Object.isFrozen(
            selected,
          ),
        ).toBe(true)

        expect(
          Object.isFrozen(
            firstActive,
          ),
        ).toBe(true)

        registry.unregister(
          alpha.id,
        )

        expect(
          service.getActive(),
        ).toBeNull()

        registry.register({
          id: alpha.id,
          name: "Alpha Restored",
          enabled: true,
        })

        const restored =
          service.getActive()

        expect(restored)
          .not.toBeNull()

        expect(restored?.id)
          .toBe(alpha.id)

        expect(restored?.name)
          .toBe("Alpha Restored")

        expect(
          Object.isFrozen(
            restored,
          ),
        ).toBe(true)

        expect(restored)
          .not.toBe(firstActive)

        expect(firstActive?.name)
          .toBe(alpha.name)
      },
    )
  },
)
TS

echo "✓ active membership harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list \
  "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" \
  2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-active-membership-consistency-contract.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE ACTIVE MEMBERSHIP CONTRACT TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/vitest-run.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary active membership harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
    2>/dev/null \
    | wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src \
    2>/dev/null \
    | wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src \
    2>/dev/null \
    | wc -l
)

ENGINE_OWNER_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner\.reset' \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c \
    -E 'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\(' \
    "$ROOT" \
    2>/dev/null || true
)

echo "Dev HTTP status          : $DEV_HTTP_STATUS"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.88 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TSC_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_STATUS"

echo
echo "Service active ID refs    : $ACTIVE_ID_REFS"
echo "Registry get refs         : $REGISTRY_GET_REFS"
echo "Registry delete refs      : $REGISTRY_DELETE_REFS"
echo "Registry clear refs       : $REGISTRY_CLEAR_REFS"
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
  echo "✓ 10 ACTIVE MEMBERSHIP TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
  PASS=0
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ ACTIVE MEMBERSHIP CONTRACT VERIFIED"
else
  echo "⚠ ACTIVE MEMBERSHIP CONTRACT FAILED"
  PASS=0
fi

if [ "$TSC_EXIT" -eq 0 ] &&
   [ "$TSC_ERRORS" -eq 0 ]; then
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

if [ "$DEV_HTTP_STATUS" = "200" ]; then
  echo "✓ DEV HTTP 200"
else
  echo "⚠ DEV HTTP $DEV_HTTP_STATUS"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION COUNT CHANGED"
  PASS=0
fi

if [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE OWNER RESET DETECTED"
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
  echo "✓ PATCH000.88 SUCCESS"
  echo
  echo "ACTIVE SELECTION   : ID BASED"
  echo "ACTIVE RESOLUTION  : MEMBERSHIP BASED"
  echo "ACTIVE REMOVE      : RESOLVES NULL"
  echo "OTHER REMOVE       : ACTIVE PRESERVED"
  echo "CLEAR MEMBERSHIP   : RESOLVES NULL"
  echo "RE-REGISTER ID     : RESOLVES AGAIN"
  echo "FAILED SELECT      : PREVIOUS PRESERVED"
  echo "DISABLED SELECT    : PREVIOUS PRESERVED"
  echo "CLEAR SELECTION    : EXPLICIT NULL"
  echo "ACTIVE SNAPSHOT    : FROZEN + ISOLATED"
else
  echo "⚠ PATCH000.88 FAILED"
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
echo "PATCH000.89 — WORKSPACE PROVIDER ACTIVE CONSISTENCY CONTRACT"

echo
echo "========================================"
echo " PATCH000.88 SELESAI"
echo "========================================"
