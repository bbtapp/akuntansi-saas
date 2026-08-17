#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.78 — WORKSPACE CONFIGURATION SNAPSHOT CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00078"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-snapshot-contract.test.ts"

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
echo "[2/9] CURRENT SNAPSHOT CONTRACT"

sed -n '1,260p' "$OWNER"

SNAPSHOT_MAP_REFS=$(
  grep -c \
    'workspaces.map' \
    "$OWNER" || true
)

SPREAD_REFS=$(
  grep -c \
    '\.\.\.workspace' \
    "$OWNER" || true
)

RUNTIME_INPUT_REFS=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$OWNER" || true
)

echo
echo "Snapshot map refs       : $SNAPSHOT_MAP_REFS"
echo "Workspace clone refs    : $SPREAD_REFS"
echo "Runtime construction    : $RUNTIME_INPUT_REFS"

echo
echo "[3/9] SNAPSHOT BOUNDARY MODEL"

cat <<'MODEL'

Owner identity snapshot:

  caller configuration
          │
          ▼
  clone Workspace entries
          │
          ▼
  owner configuration snapshot

Question A:
  If caller mutates the original ARRAY,
  does owner identity remain stable?

Question B:
  If caller replaces an ARRAY ENTRY,
  does owner identity remain stable?

Question C:
  If caller mutates a Workspace OBJECT,
  does owner identity remain stable?

Runtime boundary:

  WorkspaceRuntime currently receives
  the caller-provided workspaces.

Therefore identity snapshot isolation and
runtime object isolation are separate
contracts.

PATCH000.78 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE SNAPSHOT CONTRACT HARNESS"

cat > "$TEST_FILE" <<'TEST'
import {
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

function createConfiguration(): Workspace[] {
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

describe(
  "Workspace configuration snapshot contract",
  () => {
    it(
      "captures configuration identity independently from caller array",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        workspaces.reverse()

        const equivalent =
          createConfiguration()

        expect(
          owner.getRuntime(
            equivalent,
          ),
        ).toBe(runtime)
      },
    )

    it(
      "caller array append does not alter canonical configuration identity",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        workspaces.push({
          id: "gamma",
          name: "Gamma",
          enabled: true,
        })

        expect(
          owner.getRuntime(
            createConfiguration(),
          ),
        ).toBe(runtime)
      },
    )

    it(
      "caller array removal does not alter canonical configuration identity",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        workspaces.pop()

        expect(
          owner.getRuntime(
            createConfiguration(),
          ),
        ).toBe(runtime)
      },
    )

    it(
      "caller entry replacement does not alter canonical configuration identity",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        workspaces[0] = {
          id: "replacement",
          name: "Replacement",
          enabled: true,
        }

        expect(
          owner.getRuntime(
            createConfiguration(),
          ),
        ).toBe(runtime)
      },
    )

    it(
      "caller workspace object mutation does not alter canonical identity snapshot",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        const alpha =
          workspaces[0]

        expect(alpha).toBeDefined()

        ;(
          alpha as {
            name: string
          }
        ).name =
          "Mutated Alpha"

        expect(
          owner.getRuntime(
            createConfiguration(),
          ),
        ).toBe(runtime)
      },
    )

    it(
      "caller enabled mutation does not alter canonical identity snapshot",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        const alpha =
          workspaces[0]

        expect(alpha).toBeDefined()

        ;(
          alpha as {
            enabled: boolean
          }
        ).enabled =
          false

        expect(
          owner.getRuntime(
            createConfiguration(),
          ),
        ).toBe(runtime)
      },
    )

    it(
      "canonical identity still rejects a real later conflict after caller mutation",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        workspaces.length = 0

        expect(
          () =>
            owner.getRuntime([
              {
                id: "alpha",
                name: "Different Alpha",
                enabled: true,
              },
              {
                id: "beta",
                name: "Beta",
                enabled: true,
              },
            ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          owner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "runtime registry currently retains workspace object references",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const alpha =
          workspaces[0]

        expect(alpha).toBeDefined()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        ;(
          alpha as {
            name: string
          }
        ).name =
          "Runtime Mutation"

        expect(
          runtime.service.get(
            "alpha",
          )?.name,
        ).toBe(
          "Runtime Mutation",
        )
      },
    )

    it(
      "runtime registry is independent from caller array membership mutation",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const runtime =
          owner.getRuntime(
            workspaces,
          )

        workspaces.length = 0

        expect(
          runtime.service.list()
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
      "reset releases snapshot identity",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

        const workspaces =
          createConfiguration()

        const first =
          owner.getRuntime(
            workspaces,
          )

        owner.reset()

        const replacement:
          Workspace[] = [
            {
              id: "gamma",
              name: "Gamma",
              enabled: true,
            },
          ]

        const second =
          owner.getRuntime(
            replacement,
          )

        expect(second).not.toBe(first)

        expect(
          second.service.list()
            .map(
              workspace =>
                workspace.id,
            ),
        ).toEqual([
          "gamma",
        ])
      },
    )
  },
)
TEST

echo "✓ snapshot contract harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-configuration-snapshot-contract.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE SNAPSHOT CONTRACT TESTS"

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

echo "✓ temporary snapshot harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1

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

ENGINE_RESET=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" || true
)

ROOT_CONSTRUCTION=$(
  grep -c \
    'new WorkspaceRuntime\|new WorkspaceRegistry\|new WorkspaceService' \
    "$ROOT" || true
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET"
echo "Root domain construction : $ROOT_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.78 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $TSC_PRE_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Snapshot map refs         : $SNAPSHOT_MAP_REFS"
echo "Workspace clone refs      : $SPREAD_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET"
echo "Root domain construction  : $ROOT_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 SNAPSHOT TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS, FOUND $TEST_COUNT"
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ CURRENT SNAPSHOT CONTRACT VERIFIED"
else
  echo "⚠ SNAPSHOT CONTRACT TESTS FAILED"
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

if [ "$ENGINE_RESET" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE OWNER RESET DETECTED"
fi

if [ "$ROOT_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
fi

echo

SUCCESS=1

[ "$LIST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TEST_COUNT" -eq 10 ] || SUCCESS=0
[ "$VITEST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TSC_ERRORS" -eq 0 ] || SUCCESS=0
[ "$BUILD_EXIT" -eq 0 ] || SUCCESS=0
[ "$RUNTIME_CREATIONS" -eq 1 ] || SUCCESS=0
[ "$ENGINE_RESET" -eq 0 ] || SUCCESS=0
[ "$ROOT_CONSTRUCTION" -eq 0 ] || SUCCESS=0

if [ "$SUCCESS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.78 SUCCESS"
  echo
  echo "IDENTITY SNAPSHOT : ISOLATED"
  echo "CALLER ARRAY      : ISOLATED"
  echo "CALLER OBJECT     : IDENTITY ISOLATED"
  echo "RUNTIME OBJECT    : CURRENTLY SHARED"
  echo "RESET             : VERIFIED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.78 FAILED"
  echo
  echo "NO PRODUCTION REPAIR SHOULD BE MADE"
  echo "UNTIL SNAPSHOT BEHAVIOR IS DIAGNOSED."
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
echo "PATCH000.79 — WORKSPACE RUNTIME DATA ISOLATION SEMANTICS"

echo
echo "========================================"
echo " PATCH000.78 SELESAI"
echo "========================================"

exit 0
