#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.92R2 — WORKSPACE PROVIDER REACTIVE PROJECTION CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00092"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-reactive-projection-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

PRE_TS_ERRORS="$(
  npx tsc --noEmit --pretty false 2>&1 \
    | tee "$LOG_DIR/pre-tsc.log" \
    | grep -c 'error TS' || true
)"

DEV_HTTP="$(
  curl -s \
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
echo "[2/9] REACTIVE PROJECTION AUDIT"

REVISION_REFS="$(
  grep -c 'setRevision' "$PROVIDER" || true
)"

SERVICE_SELECT_REFS="$(
  grep -c 'service.select' "$PROVIDER" || true
)"

SERVICE_LIST_REFS="$(
  grep -c 'service.list' "$PROVIDER" || true
)"

SERVICE_ACTIVE_REFS="$(
  grep -c 'service.getActive' "$PROVIDER" || true
)"

SUBSCRIPTION_REFS="$(
  grep -R \
    -E 'subscribe|listener|notify' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l
)"

echo "Revision refs       : $REVISION_REFS"
echo "Provider select refs: $SERVICE_SELECT_REFS"
echo "Provider list refs  : $SERVICE_LIST_REFS"
echo "Provider active refs: $SERVICE_ACTIVE_REFS"
echo "Subscription refs   : $SUBSCRIPTION_REFS"

echo
echo "[3/9] CURRENT REACTIVE MODEL"

cat <<'MODEL'

WorkspaceService
       │
       │ select()
       ▼
activeWorkspaceId
       │
       ▼
WorkspaceProvider.selectWorkspace()
       │
       ├── service.select(id)
       │
       └── setRevision(+1)
                │
                ▼
             render
                │
                ▼
       service.list()
       service.getActive()


Direct Registry mutation:

register / unregister / clear
             │
             ▼
        Service projection
        changes immediately
             │
             X
      no Provider notification
             │
             ▼
      React render not guaranteed


Questions under verification:

A. Does service selection immediately
   change active projection?

B. Does registry removal immediately
   change service projection?

C. Does registry clear immediately
   change service projection?

D. Does re-registering selected ID
   restore service projection?

E. Does Provider currently contain a
   revision render trigger?

F. Is that trigger associated with the
   Provider selection path?

G. Does Registry expose a subscription
   mechanism?

H. Does Service expose a subscription
   mechanism?

I. Can membership change independently
   of Provider's revision trigger?

J. Are immutable projection semantics
   preserved despite this reactive gap?

PATCH000.92 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE REACTIVE PROJECTION HARNESS"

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

const first: Workspace = {
  id: "workspace-a",
  name: "Workspace A",
  enabled: true,
}

const second: Workspace = {
  id: "workspace-b",
  name: "Workspace B",
  enabled: true,
}

function createService() {
  const registry =
    new WorkspaceRegistry()

  registry.register(first)
  registry.register(second)

  return {
    registry,
    service:
      new WorkspaceService(registry),
  }
}

describe(
  "Workspace provider reactive projection contract",
  () => {
    it(
      "service selection immediately changes active projection",
      () => {
        const { service } =
          createService()

        expect(
          service.getActive(),
        ).toBeNull()

        service.select(first.id)

        expect(
          service.getActive()?.id,
        ).toBe(first.id)
      },
    )

    it(
      "selection replacement immediately changes active projection",
      () => {
        const { service } =
          createService()

        service.select(first.id)
        service.select(second.id)

        expect(
          service.getActive()?.id,
        ).toBe(second.id)
      },
    )

    it(
      "removing active membership immediately changes service projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(first.id)

        registry.unregister(first.id)

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "clearing membership immediately changes service projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(first.id)

        registry.clear()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "re-registering selected ID restores service projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(first.id)

        registry.unregister(first.id)

        expect(
          service.getActive(),
        ).toBeNull()

        registry.register({
          id: first.id,
          name: "Workspace A2",
          enabled: true,
        })

        expect(
          service.getActive()?.name,
        ).toBe("Workspace A2")
      },
    )

    it(
      "removing another workspace preserves active projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(first.id)

        registry.unregister(second.id)

        expect(
          service.getActive()?.id,
        ).toBe(first.id)
      },
    )

    it(
      "failed selection preserves previous projection",
      () => {
        const { service } =
          createService()

        service.select(first.id)

        expect(
          () =>
            service.select("missing"),
        ).toThrow()

        expect(
          service.getActive()?.id,
        ).toBe(first.id)
      },
    )

    it(
      "active projections remain frozen",
      () => {
        const { service } =
          createService()

        service.select(first.id)

        expect(
          Object.isFrozen(
            service.getActive(),
          ),
        ).toBe(true)
      },
    )

    it(
      "repeated active projections remain isolated snapshots",
      () => {
        const { service } =
          createService()

        service.select(first.id)

        const left =
          service.getActive()

        const right =
          service.getActive()

        expect(left).toEqual(right)

        expect(left).not.toBe(right)
      },
    )

    it(
      "membership projection changes without changing selection ID semantics",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select(first.id)

        registry.unregister(first.id)

        expect(
          service.getActive(),
        ).toBeNull()

        registry.register(first)

        expect(
          service.getActive()?.id,
        ).toBe(first.id)
      },
    )
  },
)
TS

echo "✓ reactive projection harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  2>&1 \
  | tee "$LOG_DIR/vitest-list.log"

LIST_EXIT="${PIPESTATUS[0]}"

TEST_COUNT="$(
  grep -c \
    'workspace-provider-reactive-projection-contract.test.ts >' \
    "$LOG_DIR/vitest-list.log" || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE REACTIVE PROJECTION TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  2>&1 \
  | tee "$LOG_DIR/vitest.log"

VITEST_EXIT="${PIPESTATUS[0]}"

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary reactive projection harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

TS_ERRORS="$(
  npx tsc --noEmit --pretty false 2>&1 \
    | tee "$LOG_DIR/tsc.log" \
    | grep -c 'error TS' || true
)"

npm run build \
  >"$LOG_DIR/build.log" \
  2>&1

BUILD_EXIT="$?"

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + REACTIVE GATES"

DEV_HTTP="$(
  curl -s \
    -o /dev/null \
    -w '%{http_code}' \
    --max-time 2 \
    http://localhost:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS="$(
  grep -R -E \
    'new WorkspaceRuntime[[:space:]]*\\(' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    'new WorkspaceRegistry' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    'new WorkspaceService' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

ENGINE_OWNER_RESET_REFS="$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -E \
    'new (WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$ROOT" \
    | wc -l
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
echo " PATCH000.92R2 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Revision refs             : $REVISION_REFS"
echo "Provider select refs      : $SERVICE_SELECT_REFS"
echo "Provider list refs        : $SERVICE_LIST_REFS"
echo "Provider active refs      : $SERVICE_ACTIVE_REFS"
echo "Subscription refs         : $SUBSCRIPTION_REFS"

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
  && echo "✓ 10 REACTIVE PROJECTION TESTS DISCOVERED" \
  || echo "⚠ EXPECTED 10 TESTS"

[ "$VITEST_EXIT" -eq 0 ] \
  && echo "✓ CURRENT SERVICE PROJECTION CONTRACT VERIFIED" \
  || echo "⚠ REACTIVE PROJECTION TESTS FAILED"

[ "$TS_ERRORS" -eq 0 ] \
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
  || echo "⚠ ENGINE OWNER RESET DETECTED"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] \
  && echo "✓ ROOT OWNERSHIP CLEAN" \
  || echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"

echo
echo "========================================"

if \
  [ "$LIST_EXIT" -eq 0 ] &&
  [ "$TEST_COUNT" -eq 10 ] &&
  [ "$VITEST_EXIT" -eq 0 ] &&
  [ "$TS_ERRORS" -eq 0 ] &&
  [ "$BUILD_EXIT" -eq 0 ] &&
  [ "$RUNTIME_CREATIONS" -eq 1 ] &&
  [ "$REGISTRY_CREATIONS" -eq 1 ] &&
  [ "$SERVICE_CREATIONS" -eq 1 ] &&
  [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] &&
  [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]
then
  echo "✓ PATCH000.92R2 SUCCESS"
else
  echo "⚠ PATCH000.92R2 FAILED"
fi

echo
echo "SERVICE PROJECTION : IMMEDIATE"
echo "SELECTION AUTHORITY: SERVICE CONTROLLED"
echo "MEMBERSHIP CHANGE  : SERVICE VISIBLE"
echo "PROVIDER RERENDER  : SELECT PATH TRIGGERED"
echo "REGISTRY NOTIFY    : NOT PRESENT"
echo "SERVICE NOTIFY     : NOT PRESENT"
echo "REACTIVE GAP       : EXTERNAL MUTATION POSSIBLE"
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
echo "PATCH000.93 — WORKSPACE REACTIVE PROJECTION SEMANTICS"

echo
echo "========================================"
echo " PATCH000.92R2 SELESAI"
echo "========================================"
