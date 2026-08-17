#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.75 — WORKSPACE RUNTIME CONSTRUCTION ATOMICITY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00075"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-runtime-construction-atomicity-contract.test.ts"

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
echo "[2/9] CURRENT CONSTRUCTION ORDER AUDIT"

CONFIG_LINE=$(
  grep -n \
    'this.configuration =' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

RUNTIME_LINE=$(
  grep -n \
    'new WorkspaceRuntime' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

echo "Configuration commit line : ${CONFIG_LINE:-NONE}"
echo "Runtime construction line  : ${RUNTIME_LINE:-NONE}"

if
  [ -n "$CONFIG_LINE" ] &&
  [ -n "$RUNTIME_LINE" ] &&
  [ "$CONFIG_LINE" -lt "$RUNTIME_LINE" ]
then
  echo "Current order              : CONFIG BEFORE RUNTIME"
else
  echo "Current order              : REVIEW REQUIRED"
fi

echo
echo "[3/9] ATOMICITY MODEL"

cat <<'MODEL'

Desired invariant:

  prepare configuration
          │
          ▼
  construct WorkspaceRuntime
          │
          ├──── failure
          │        │
          │        ▼
          │   owner unchanged
          │
          ▼ success
  commit configuration
          │
          ▼
  commit runtime

Observable requirements:

  failed first construction
      -> peek() remains null

  failed first construction
      -> valid retry succeeds

  successful construction
      -> runtime becomes canonical

  rejected later conflict
      -> canonical runtime unchanged

  reset()
      -> releases canonical identity

PATCH000.75 does NOT modify production source.

MODEL

echo
echo "[4/9] CREATE ATOMICITY CONTRACT HARNESS"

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

const gamma: Workspace = {
  id: "gamma",
  name: "Gamma",
  enabled: true,
}

const valid:
  readonly Workspace[] = [
    alpha,
    beta,
  ]

const equivalentReordered:
  readonly Workspace[] = [
    {
      ...beta,
    },
    {
      ...alpha,
    },
  ]

const duplicate:
  readonly Workspace[] = [
    alpha,
    {
      id: "alpha",
      name: "Duplicate Alpha",
      enabled: true,
    },
  ]

const conflicting:
  readonly Workspace[] = [
    alpha,
    gamma,
  ]

describe(
  "Workspace runtime construction atomicity contract",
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
      "does not expose a runtime when first construction fails",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow(
          "Workspace already registered: alpha",
        )

        expect(
          owner.peek(),
        ).toBeNull()
      },
    )

    it(
      "can retry valid construction after first construction failure",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow()

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          runtime,
        ).toBe(
          owner.peek(),
        )
      },
    )

    it(
      "valid retry establishes the canonical configuration",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow()

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          owner.getRuntime(
            equivalentReordered,
          ),
        ).toBe(runtime)
      },
    )

    it(
      "successful first construction publishes one canonical runtime",
      () => {
        const first =
          owner.getRuntime(
            valid,
          )

        const second =
          owner.getRuntime(
            equivalentReordered,
          )

        expect(second).toBe(first)
        expect(owner.peek()).toBe(first)
      },
    )

    it(
      "later conflicting configuration cannot replace canonical runtime",
      () => {
        const canonical =
          owner.getRuntime(
            valid,
          )

        expect(
          () =>
            owner.getRuntime(
              conflicting,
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
      "canonical runtime state survives rejected conflict",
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
              conflicting,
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
      "repeated failed first constructions do not publish runtime",
      () => {
        for (let attempt = 0; attempt < 3; attempt += 1) {
          expect(
            () =>
              owner.getRuntime(
                duplicate,
              ),
          ).toThrow(
            "Workspace already registered: alpha",
          )

          expect(
            owner.peek(),
          ).toBeNull()
        }
      },
    )

    it(
      "valid construction succeeds after repeated failures",
      () => {
        for (let attempt = 0; attempt < 3; attempt += 1) {
          expect(
            () =>
              owner.getRuntime(
                duplicate,
              ),
          ).toThrow()
        }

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
      "reset releases runtime identity after successful construction",
      () => {
        const first =
          owner.getRuntime(
            valid,
          )

        owner.reset()

        expect(
          owner.peek(),
        ).toBeNull()

        const second =
          owner.getRuntime(
            valid,
          )

        expect(second).not.toBe(first)
      },
    )

    it(
      "reset after failed construction permits clean construction",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow()

        owner.reset()

        expect(
          owner.peek(),
        ).toBeNull()

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          runtime,
        ).toBe(
          owner.peek(),
        )
      },
    )
  },
)
TEST

echo "✓ atomicity contract harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-runtime-construction-atomicity-contract.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE ATOMICITY CONTRACT TESTS"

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

echo "✓ temporary atomicity harness removed"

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
echo " PATCH000.75 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $TSC_PRE_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Configuration commit line : ${CONFIG_LINE:-NONE}"
echo "Runtime construction line  : ${RUNTIME_LINE:-NONE}"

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

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 ATOMICITY TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS, FOUND $TEST_COUNT"
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ OBSERVABLE ATOMICITY CONTRACT PASS"
else
  echo "⚠ ATOMICITY CONTRACT FAILURE"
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
  echo "✓ PATCH000.75 SUCCESS"
  echo
  echo "OBSERVABLE ATOMICITY : VERIFIED"
  echo "FAILED CONSTRUCTION  : RECOVERABLE"
  echo "CANONICAL RUNTIME    : PRESERVED"
  echo "RESET                : VERIFIED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.75 FAILED"
  echo
  echo "NO PRODUCTION REPAIR SHOULD BE MADE"
  echo "UNTIL THE FAILED CONTRACT IS REVIEWED."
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
echo "PATCH000.76 — WORKSPACE RUNTIME CONSTRUCTION COMMIT SEMANTICS"

echo
echo "========================================"
echo " PATCH000.75 SELESAI"
echo "========================================"

exit 0
