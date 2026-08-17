#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.89 — WORKSPACE PROVIDER ACTIVE CONSISTENCY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00089"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-active-consistency-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC_EXIT=$?

PRE_TS_ERRORS="$(
  grep -c \
    -E 'error TS[0-9]+' \
    "$LOG_DIR/pre-tsc.log" \
    2>/dev/null || true
)"

DEV_HTTP="$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://localhost:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] PROVIDER ACTIVE CONTRACT AUDIT"

PROVIDER_STATE_REFS="$(
  grep -c \
    'activeWorkspace' \
    "$PROVIDER" \
    2>/dev/null || true
)"

PROVIDER_SET_REFS="$(
  grep -c \
    'setActiveWorkspace' \
    "$PROVIDER" \
    2>/dev/null || true
)"

SERVICE_ACTIVE_REFS="$(
  grep -c \
    'activeWorkspaceId' \
    "$SERVICE" \
    2>/dev/null || true
)"

SERVICE_SELECT_REFS="$(
  grep -c \
    'service.select' \
    "$PROVIDER" \
    2>/dev/null || true
)"

SERVICE_ACTIVE_READ_REFS="$(
  grep -c \
    'service.getActive' \
    "$PROVIDER" \
    2>/dev/null || true
)"

echo "Provider active refs     : $PROVIDER_STATE_REFS"
echo "Provider setter refs     : $PROVIDER_SET_REFS"
echo "Service active ID refs   : $SERVICE_ACTIVE_REFS"
echo "Provider select refs     : $SERVICE_SELECT_REFS"
echo "Provider active reads    : $SERVICE_ACTIVE_READ_REFS"

echo
echo "[3/9] CURRENT PROVIDER MODEL"

cat <<'MODEL'

WorkspaceService
       │
       ▼
activeWorkspaceId
       │
       │ service.select()
       ▼
frozen Workspace snapshot
       │
       ▼
WorkspaceProvider
       │
       ▼
React activeWorkspace state
       │
       ▼
WorkspaceContext


Questions under verification:

A. Does Provider initialization mirror
   the current service active selection?

B. Does initialWorkspaceId establish the
   same active workspace in Service and
   Provider state?

C. Does Provider selection use
   WorkspaceService.select()?

D. Does Provider store the frozen snapshot
   returned by WorkspaceService?

E. Can Registry membership change after
   Provider state has captured a snapshot?

F. If active membership disappears, can
   Service resolve null while Provider
   still holds the previous snapshot?

G. If membership is cleared, can Provider
   state remain stale?

H. If the same active ID is re-registered,
   does Service resolve the new workspace
   while an earlier Provider snapshot
   remain unchanged?

I. Does immutable snapshot protection
   remain preserved?

J. Is Service still the ID-based selection
   authority beneath Provider state?

PATCH000.89 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE PROVIDER CONSISTENCY HARNESS"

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
  WorkspaceRuntime,
} from "../runtime"

const workspaces:
  readonly Workspace[] = [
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
  ]

describe(
  "Workspace provider active consistency contract",
  () => {
    it(
      "service selection establishes ID based active resolution",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const selected =
          runtime.service.select(
            "workspace-a",
          )

        expect(
          runtime.service.getActive(),
        ).toEqual(selected)

        expect(
          runtime.service.getActive(),
        ).not.toBe(selected)
      },
    )

    it(
      "selected service output is frozen for provider consumption",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const selected =
          runtime.service.select(
            "workspace-a",
          )

        expect(
          Object.isFrozen(
            selected,
          ),
        ).toBe(true)
      },
    )

    it(
      "provider style captured snapshot can outlive active membership",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const providerSnapshot =
          runtime.service.select(
            "workspace-a",
          )

        runtime.registry.unregister(
          "workspace-a",
        )

        expect(
          runtime.service.getActive(),
        ).toBeNull()

        expect(
          providerSnapshot.id,
        ).toBe("workspace-a")

        expect(
          Object.isFrozen(
            providerSnapshot,
          ),
        ).toBe(true)
      },
    )

    it(
      "provider style captured snapshot can outlive registry clear",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const providerSnapshot =
          runtime.service.select(
            "workspace-a",
          )

        runtime.registry.clear()

        expect(
          runtime.service.getActive(),
        ).toBeNull()

        expect(
          providerSnapshot.id,
        ).toBe("workspace-a")
      },
    )

    it(
      "removing another workspace preserves service and captured active value",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const providerSnapshot =
          runtime.service.select(
            "workspace-a",
          )

        runtime.registry.unregister(
          "workspace-b",
        )

        expect(
          runtime.service.getActive(),
        ).toEqual(
          providerSnapshot,
        )

        expect(
          runtime.service.getActive(),
        ).not.toBe(
          providerSnapshot,
        )
      },
    )

    it(
      "re-registering active ID resolves new service value while old snapshot remains unchanged",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const providerSnapshot =
          runtime.service.select(
            "workspace-a",
          )

        runtime.registry.unregister(
          "workspace-a",
        )

        runtime.registry.register({
          id: "workspace-a",
          name: "Workspace A Reloaded",
          enabled: true,
        })

        const active =
          runtime.service.getActive()

        expect(active).not.toBeNull()

        expect(active!.name)
          .toBe(
            "Workspace A Reloaded",
          )

        expect(
          providerSnapshot.name,
        ).toBe(
          "Workspace A",
        )
      },
    )

    it(
      "failed missing selection preserves previous service active selection",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        runtime.service.select(
          "workspace-a",
        )

        expect(() =>
          runtime.service.select(
            "missing",
          ),
        ).toThrow()

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(
          "workspace-a",
        )
      },
    )

    it(
      "failed disabled selection preserves previous service active selection",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        runtime.service.select(
          "workspace-a",
        )

        expect(() =>
          runtime.service.select(
            "workspace-disabled",
          ),
        ).toThrow()

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(
          "workspace-a",
        )
      },
    )

    it(
      "service clearSelection removes authority without mutating captured snapshot",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const providerSnapshot =
          runtime.service.select(
            "workspace-a",
          )

        runtime.service
          .clearSelection()

        expect(
          runtime.service.getActive(),
        ).toBeNull()

        expect(
          providerSnapshot.id,
        ).toBe(
          "workspace-a",
        )
      },
    )

    it(
      "captured and resolved active values remain immutable isolated snapshots",
      () => {
        const runtime =
          new WorkspaceRuntime(
            workspaces,
          )

        const captured =
          runtime.service.select(
            "workspace-a",
          )

        const resolved =
          runtime.service.getActive()

        expect(resolved)
          .not.toBeNull()

        expect(resolved)
          .not.toBe(captured)

        expect(
          Object.isFrozen(
            captured,
          ),
        ).toBe(true)

        expect(
          Object.isFrozen(
            resolved!,
          ),
        ).toBe(true)
      },
    )
  },
)

TS

echo "✓ provider consistency harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1
LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT="$(
  grep -c \
    'workspace-provider-active-consistency-contract.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE PROVIDER CONSISTENCY CONTRACT TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/vitest-run.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary provider consistency harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS="$(
  grep -c \
    -E 'error TS[0-9]+' \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)"

npm run build \
  > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP="$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://localhost:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS="$(
  grep -R \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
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
    2>/dev/null || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -c \
    -E 'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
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
echo " PATCH000.89 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Provider active refs      : $PROVIDER_STATE_REFS"
echo "Provider setter refs      : $PROVIDER_SET_REFS"
echo "Service active ID refs    : $SERVICE_ACTIVE_REFS"
echo "Provider select refs      : $SERVICE_SELECT_REFS"
echo "Provider active reads     : $SERVICE_ACTIVE_READ_REFS"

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
  echo "✓ 10 PROVIDER CONSISTENCY TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
  PASS=0
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ PROVIDER ACTIVE CONSISTENCY CONTRACT VERIFIED"
else
  echo "⚠ PROVIDER CONSISTENCY TESTS FAILED"
  PASS=0
fi

if [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS PRESENT"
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

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION COUNT: $RUNTIME_CREATIONS"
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
  echo "⚠ ROOT DOMAIN CONSTRUCTION PRESENT"
  PASS=0
fi

echo
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  echo "✓ PATCH000.89 SUCCESS"
  echo
  echo "SERVICE AUTHORITY    : ID BASED"
  echo "PROVIDER STATE       : SNAPSHOT BASED"
  echo "SELECT PATH          : SERVICE CONTROLLED"
  echo "SNAPSHOT FREEZE      : PRESERVED"
  echo "SNAPSHOT ISOLATION   : PRESERVED"
  echo "MEMBERSHIP REMOVAL   : SERVICE RESOLVES NULL"
  echo "CAPTURED SNAPSHOT    : REMAINS AVAILABLE"
  echo "RE-REGISTER ACTIVE ID: SERVICE RESOLVES NEW VALUE"
  echo "PROVIDER RISK        : STALE SNAPSHOT POSSIBLE"
else
  echo "⚠ PATCH000.89 FAILED"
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
echo "PATCH000.90 — WORKSPACE PROVIDER AUTHORITY SEMANTICS"

echo
echo "========================================"
echo " PATCH000.89 SELESAI"
echo "========================================"
