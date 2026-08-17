#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.71 — WORKSPACE CONFIGURATION ORDER CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00071"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-order-contract.test.ts"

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

PRE_TS_ERRORS=$(
  grep -c "error TS" "$LOG_DIR/tsc-pre.log" \
    2>/dev/null || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] CURRENT ORDER CONTRACT"

if [ -f "$OWNER" ]; then
  sed -n '1,260p' "$OWNER"
else
  echo "ERROR: WorkspaceRuntimeOwner not found"
  exit 1
fi

ORDER_INDEX_REFS=$(
  grep -c 'right\[index\]' "$OWNER" \
    2>/dev/null || true
)

LENGTH_GUARD_REFS=$(
  grep -c 'left.length !== right.length' "$OWNER" \
    2>/dev/null || true
)

CONFLICT_GUARD_REFS=$(
  grep -c 'Workspace runtime configuration conflict' "$OWNER" \
    2>/dev/null || true
)

echo
echo "Order index refs    : $ORDER_INDEX_REFS"
echo "Length guard refs   : $LENGTH_GUARD_REFS"
echo "Conflict guard refs : $CONFLICT_GUARD_REFS"

echo
echo "[3/9] REGISTRY DUPLICATE CONTRACT"

if [ -f "$REGISTRY" ]; then
  sed -n '1,260p' "$REGISTRY"
else
  echo "WorkspaceRegistry path not found at:"
  echo "$REGISTRY"
  echo
  echo "Searching registry source..."
  find src/shared/workspace \
    -type f \
    \( -name '*Registry*.ts' -o -name '*registry*.ts' \) \
    -print
fi

echo
echo "[4/9] CREATE ORDER CONTRACT HARNESS"

cat > "$TEST_FILE" <<'TS'
// @vitest-environment node

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  WorkspaceRuntimeOwner,
} from "../runtime"

import type {
  Workspace,
} from "../contracts"

const workspaceA: Workspace = {
  id: "a",
  name: "Workspace A",
  enabled: true,
}

const workspaceB: Workspace = {
  id: "b",
  name: "Workspace B",
  enabled: true,
}

const workspaceC: Workspace = {
  id: "c",
  name: "Workspace C",
  enabled: true,
}

describe(
  "Workspace configuration order contract",
  () => {
    let owner:
      WorkspaceRuntimeOwner | null = null

    const createOwner = () => {
      owner =
        new WorkspaceRuntimeOwner()

      return owner
    }

    afterEach(() => {
      owner?.reset()
      owner = null
    })

    it(
      "reuses runtime for the same configuration order",
      () => {
        const currentOwner =
          createOwner()

        const first =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        const second =
          currentOwner.getRuntime([
            { ...workspaceA },
            { ...workspaceB },
            { ...workspaceC },
          ])

        expect(second).toBe(first)
      },
    )

    it(
      "currently rejects equivalent configuration in reverse order",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceC,
            workspaceB,
            workspaceA,
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "currently rejects equivalent configuration in rotated order",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceB,
            workspaceC,
            workspaceA,
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "rejects a configuration with a different length",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceA,
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "rejects renamed workspace configuration",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceA,
            {
              ...workspaceB,
              name: "Workspace B Renamed",
            },
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "rejects changed enabled state",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceA,
            {
              ...workspaceB,
              enabled: false,
            },
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "preserves canonical runtime after rejected order conflict",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceB,
            workspaceA,
          ]),
        ).toThrow()

        const resolved =
          currentOwner.getRuntime([
            { ...workspaceA },
            { ...workspaceB },
          ])

        expect(resolved).toBe(canonical)
        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "reset releases order identity",
      () => {
        const currentOwner =
          createOwner()

        const first =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
          ])

        currentOwner.reset()

        const second =
          currentOwner.getRuntime([
            workspaceB,
            workspaceA,
          ])

        expect(second).not.toBe(first)

        expect(
          second.service.list().map(
            workspace => workspace.id,
          ),
        ).toEqual([
          "b",
          "a",
        ])
      },
    )
  },
)
TS

echo "✓ order contract harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1
LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-configuration-order-contract.test.ts' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[6/9] EXECUTE ORDER CONTRACT TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1
VITEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"
echo "✓ temporary order harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c "error TS" "$LOG_DIR/tsc.log" \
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
    http://127.0.0.1:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src/shared/workspace \
    src/shared/platform \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    src/shared/platform \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src/shared/workspace \
    src/shared/platform \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

ENGINE_RESET_REFS=$(
  grep -c 'workspaceRuntimeOwner.reset' \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E -c \
    'new (WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    src/main.tsx \
    2>/dev/null || true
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
echo " PATCH000.71 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Order index refs          : $ORDER_INDEX_REFS"
echo "Length guard refs         : $LENGTH_GUARD_REFS"
echo "Conflict guard refs       : $CONFLICT_GUARD_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

FAILED=0

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 8 ]; then
  echo "✓ 8 ORDER CONTRACT TESTS DISCOVERED"
else
  echo "⚠ ORDER TEST DISCOVERY FAILED"
  FAILED=1
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ CURRENT ORDER CONTRACT VERIFIED"
else
  echo "⚠ ORDER CONTRACT TESTS FAILED"
  FAILED=1
fi

if [ "$TSC_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  FAILED=1
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  FAILED=1
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION PATH CHANGED"
  FAILED=1
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE OWNER RESET DETECTED"
  FAILED=1
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
  FAILED=1
fi

echo
echo "CURRENT ORDER SEMANTICS:"
echo
echo "  [A, B, C]"
echo "      ↓"
echo "  establishes canonical configuration"
echo
echo "  [A, B, C]"
echo "      ↓"
echo "  equivalent"
echo "      ↓"
echo "  canonical runtime reused"
echo
echo "  [C, B, A]"
echo "      ↓"
echo "  same workspace set"
echo "  but different order"
echo "      ↓"
echo "  CURRENTLY CONFLICT"
echo
echo "  rejected conflict"
echo "      ↓"
echo "  canonical runtime preserved"
echo
echo "  reset()"
echo "      ↓"
echo "  order identity released"

echo
if [ "$FAILED" -eq 0 ]; then
  echo "========================================"
  echo "✓ PATCH000.71 SUCCESS"
  echo
  echo "ORDER IDENTITY : CURRENT BEHAVIOR VERIFIED"
  echo "SAME ORDER     : REUSED"
  echo "DIFFERENT ORDER: CURRENTLY REJECTED"
  echo "RUNTIME PATH   : SINGLE"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.71 FAILED"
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
echo "NEXT AFTER REVIEW:"
echo "PATCH000.72 — WORKSPACE CONFIGURATION ORDER SEMANTICS"

echo
echo "Logs:"
echo "$LOG_DIR"

echo
echo "========================================"
echo " PATCH000.71 SELESAI"
echo "========================================"

exit "$FAILED"
