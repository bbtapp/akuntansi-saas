#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.74 — WORKSPACE CONFIGURATION DUPLICATE ID CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00074"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-duplicate-id-contract.test.ts"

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
  > "$LOG_DIR/tsc-pre.log" 2>&1

TSC_PRE_EXIT=$?

TSC_PRE_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc-pre.log" || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $TSC_PRE_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] DUPLICATE ID CONTRACT AUDIT"

REGISTRY_DUPLICATE_GUARD=$(
  grep -c \
    'Workspace already registered' \
    "$REGISTRY" || true
)

RUNTIME_REGISTER_REFS=$(
  grep -c \
    'registry.register' \
    "$RUNTIME" || true
)

OWNER_CONFIGURATION_ASSIGN=$(
  grep -c \
    'this.configuration =' \
    "$OWNER" || true
)

OWNER_RUNTIME_ASSIGN=$(
  grep -c \
    'this.runtime =' \
    "$OWNER" || true
)

OWNER_CONFLICT_GUARD=$(
  grep -c \
    'Workspace runtime configuration conflict' \
    "$OWNER" || true
)

echo "Registry duplicate guard : $REGISTRY_DUPLICATE_GUARD"
echo "Runtime register refs     : $RUNTIME_REGISTER_REFS"
echo "Owner configuration assign: $OWNER_CONFIGURATION_ASSIGN"
echo "Owner runtime assign      : $OWNER_RUNTIME_ASSIGN"
echo "Owner conflict guard      : $OWNER_CONFLICT_GUARD"

echo
echo "[3/9] CURRENT FAILURE PATH"

echo
echo "  getRuntime([A, A])"
echo "          │"
echo "          ▼"
echo "  configuration snapshot"
echo "          │"
echo "          ▼"
echo "  new WorkspaceRuntime"
echo "          │"
echo "          ▼"
echo "  registry.register(A)"
echo "          │"
echo "          ▼"
echo "  registry.register(A)"
echo "          │"
echo "          ▼"
echo "  duplicate error"
echo
echo "Question under verification:"
echo "  Does failed first construction leave"
echo "  the owner externally recoverable?"

echo
echo "[4/9] CREATE DUPLICATE ID HARNESS"

cat > "$TEST_FILE" <<'TEST'
import {
  afterEach,
  beforeEach,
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

const duplicateAlpha:
  readonly Workspace[] = [
    alpha,
    {
      id: "alpha",
      name: "Alpha Duplicate",
      enabled: true,
    },
  ]

const valid:
  readonly Workspace[] = [
    alpha,
    beta,
  ]

describe(
  "Workspace configuration duplicate ID contract",
  () => {
    let owner:
      WorkspaceRuntimeOwner

    beforeEach(() => {
      owner =
        new WorkspaceRuntimeOwner()
    })

    afterEach(() => {
      owner.reset()
    })

    it(
      "rejects duplicate workspace IDs during first runtime construction",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicateAlpha,
            ),
        ).toThrow(
          "Workspace already registered: alpha",
        )
      },
    )

    it(
      "does not expose a runtime after duplicate construction failure",
      () => {
        try {
          owner.getRuntime(
            duplicateAlpha,
          )
        } catch {
          // expected
        }

        expect(
          owner.peek(),
        ).toBeNull()
      },
    )

    it(
      "allows a valid configuration after failed duplicate construction",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicateAlpha,
            ),
        ).toThrow(
          "Workspace already registered: alpha",
        )

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          runtime.service
            .list()
            .map(
              workspace =>
                workspace.id,
            ),
        ).toEqual([
          "alpha",
          "beta",
        ])
      },
    )

    it(
      "valid configuration becomes canonical after duplicate failure",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicateAlpha,
            ),
        ).toThrow()

        const canonical =
          owner.getRuntime(
            valid,
          )

        const equivalent:
          readonly Workspace[] = [
            {
              id: "beta",
              name: "Beta",
              enabled: true,
            },
            {
              id: "alpha",
              name: "Alpha",
              enabled: true,
            },
          ]

        expect(
          owner.getRuntime(
            equivalent,
          ),
        ).toBe(canonical)
      },
    )

    it(
      "duplicate configuration cannot replace an existing canonical runtime",
      () => {
        const canonical =
          owner.getRuntime(
            valid,
          )

        expect(
          () =>
            owner.getRuntime(
              duplicateAlpha,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          owner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "canonical runtime remains usable after rejected duplicate configuration",
      () => {
        const canonical =
          owner.getRuntime(
            valid,
          )

        canonical.service.select(
          "beta",
        )

        expect(
          () =>
            owner.getRuntime(
              duplicateAlpha,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          owner.peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("beta")
      },
    )

    it(
      "reset permits construction after duplicate failure",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicateAlpha,
            ),
        ).toThrow()

        owner.reset()

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          runtime.service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "duplicate IDs are rejected even when duplicate entries are identical",
      () => {
        const identicalDuplicates:
          readonly Workspace[] = [
            alpha,
            {
              ...alpha,
            },
          ]

        expect(
          () =>
            owner.getRuntime(
              identicalDuplicates,
            ),
        ).toThrow(
          "Workspace already registered: alpha",
        )
      },
    )
  },
)
TEST

echo "✓ duplicate ID contract harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-configuration-duplicate-id-contract.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE DUPLICATE ID CONTRACT TESTS"

npx vitest run "$TEST_FILE" \
  --environment node \
  --reporter verbose \
  2>&1 |
  tee "$LOG_DIR/vitest.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

cleanup
trap - EXIT

echo "✓ temporary duplicate ID harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" || true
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
    -w "%{http_code}" \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src |
  wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src |
  wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src |
  wc -l
)

ENGINE_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c \
    'new WorkspaceRuntime\|new WorkspaceRegistry\|new WorkspaceService' \
    "$ROOT" || true
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"
echo
echo "========================================"
echo " PATCH000.74 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $TSC_PRE_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Registry duplicate guard  : $REGISTRY_DUPLICATE_GUARD"
echo "Runtime register refs      : $RUNTIME_REGISTER_REFS"
echo "Owner conflict guard       : $OWNER_CONFLICT_GUARD"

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

if [ "$TEST_COUNT" -eq 8 ]; then
  echo "✓ 8 DUPLICATE ID TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 8 TESTS, FOUND $TEST_COUNT"
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ DUPLICATE ID CONTRACT TESTS PASS"
else
  echo "⚠ DUPLICATE ID CONTRACT EXPOSED FAILURE"
fi

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION PATH CHANGED"
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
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

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "========================================"
  echo "✓ PATCH000.74 SUCCESS"
  echo
  echo "DUPLICATE ID       : CONTRACT VERIFIED"
  echo "FAILED CONSTRUCTION: RECOVERABLE"
  echo "CANONICAL RUNTIME  : PRESERVED"
  echo "RUNTIME PATH       : SINGLE"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.74 CONTRACT FAILURE"
  echo
  echo "EXPECTED DIAGNOSIS:"
  echo "  failed first runtime construction"
  echo "  may leave owner configuration state"
  echo "  assigned before runtime exists"
  echo
  echo "NO PRODUCTION REPAIR SHOULD BE MADE"
  echo "UNTIL FAILURE OUTPUT IS REVIEWED."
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
echo "NEXT AFTER REVIEW:"
echo "PATCH000.75 — WORKSPACE RUNTIME CONSTRUCTION ATOMICITY"

echo
echo "========================================"
echo " PATCH000.74 SELESAI"
echo "========================================"

exit 0
