#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.73R — ORDER LIFECYCLE HARNESS REPAIR"
echo "========================================"

LOG_DIR="/tmp/patch00073r"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
CONFIG="src/shared/workspace/config/workspaces.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-order-lifecycle-repair.test.ts"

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

TSC_PRE=$?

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
echo "[2/9] DIAGNOSE PREVIOUS FAILURE"

echo "Previous failing path:"
echo
echo "  custom configuration"
echo "          │"
echo "          ▼"
echo "  workspaceRuntimeOwner"
echo "          │"
echo "          ▼"
echo "  PlatformRuntime.start()"
echo "          │"
echo "          ▼"
echo "  WorkspaceEngine"
echo "          │"
echo "          ▼"
echo "  getRuntime(defaultWorkspaces)"
echo "          │"
echo "          ▼"
echo "  configuration conflict"
echo

echo "Repair:"
echo "  order verification      = custom owner lifecycle"
echo "  platform verification   = canonical default configuration"
echo "  conflict verification   = custom vs platform defaults"
echo "  production source       = untouched"

echo
echo "[3/9] CONTRACT AUDIT"

ORDER_INDEX_REFS=$(
  grep -c \
    'right\[index\]' \
    "$OWNER" || true
)

ID_LOOKUP_REFS=$(
  grep -c \
    'rightById\|leftIds\|workspace.id' \
    "$OWNER" || true
)

CONFLICT_REFS=$(
  grep -c \
    'Workspace runtime configuration conflict' \
    "$OWNER" || true
)

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" || true
)

ENGINE_DEFAULT_REFS=$(
  grep -c \
    'defaultWorkspaces' \
    "$ENGINE" || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" || true
)

echo "Position index refs       : $ORDER_INDEX_REFS"
echo "ID lookup refs            : $ID_LOOKUP_REFS"
echo "Conflict guard refs       : $CONFLICT_REFS"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo "Engine default refs       : $ENGINE_DEFAULT_REFS"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"

echo
echo "[4/9] CREATE REPAIRED HARNESS"

cat > "$TEST_FILE" <<'TEST'
import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  defaultWorkspaces,
  workspaceRuntimeOwner,
} from "../index"

import type {
  Workspace,
} from "../index"

import {
  PlatformBootstrap,
  defaultManifests,
} from "../../platform/bootstrap"

import {
  PlatformRuntime,
} from "../../platform/runtime"

const workspaces: readonly Workspace[] = [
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
  {
    id: "gamma",
    name: "Gamma",
    enabled: true,
  },
]

const reversed:
  readonly Workspace[] = [
    workspaces[2]!,
    workspaces[1]!,
    workspaces[0]!,
  ]

const rotated:
  readonly Workspace[] = [
    workspaces[1]!,
    workspaces[2]!,
    workspaces[0]!,
  ]

function createPlatformRuntime():
  PlatformRuntime {
  const bootstrap =
    new PlatformBootstrap()

  bootstrap.registerMany(
    defaultManifests,
  )

  return new PlatformRuntime(
    bootstrap,
  )
}

describe(
  "Workspace configuration order lifecycle repaired",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "reuses canonical runtime for reversed configuration",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        const reordered =
          workspaceRuntimeOwner.getRuntime(
            reversed,
          )

        expect(
          reordered,
        ).toBe(canonical)
      },
    )

    it(
      "reuses canonical runtime for rotated configuration",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        const reordered =
          workspaceRuntimeOwner.getRuntime(
            rotated,
          )

        expect(
          reordered,
        ).toBe(canonical)
      },
    )

    it(
      "preserves selection across reordered owner access",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        canonical.service.select(
          "beta",
        )

        const reordered =
          workspaceRuntimeOwner.getRuntime(
            reversed,
          )

        expect(
          reordered.service
            .getActive()?.id,
        ).toBe("beta")
      },
    )

    it(
      "canonical platform configuration survives stop and restart",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(
          canonical,
        ).not.toBeNull()

        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "canonical platform workspace selection survives restart",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(
          canonical,
        ).not.toBeNull()

        const first =
          defaultWorkspaces[0]

        expect(
          first,
        ).toBeDefined()

        canonical!.service.select(
          first!.id,
        )

        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe(first!.id)

        await runtime.stop()
      },
    )

    it(
      "custom configuration correctly conflicts with platform defaults",
      async () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        const runtime =
          createPlatformRuntime()

        await expect(
          runtime.start(),
        ).rejects.toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "reordered custom configuration remains canonical after platform conflict",
      async () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        expect(
          workspaceRuntimeOwner.getRuntime(
            rotated,
          ),
        ).toBe(canonical)

        const runtime =
          createPlatformRuntime()

        await expect(
          runtime.start(),
        ).rejects.toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          workspaceRuntimeOwner.getRuntime(
            reversed,
          ),
        ).toBe(canonical)
      },
    )

    it(
      "reset releases custom identity so platform may establish defaults",
      async () => {
        workspaceRuntimeOwner.getRuntime(
          reversed,
        )

        workspaceRuntimeOwner.reset()

        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(
          canonical,
        ).not.toBeNull()

        expect(
          canonical!.service.list(),
        ).toEqual(
          defaultWorkspaces,
        )

        await runtime.stop()
      },
    )

    it(
      "platform restart preserves default configuration identity",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const first =
          workspaceRuntimeOwner.peek()

        expect(first).not.toBeNull()

        await runtime.stop()
        await runtime.start()

        const second =
          workspaceRuntimeOwner.peek()

        expect(second).toBe(first)

        await runtime.stop()
      },
    )

    it(
      "order semantics and platform lifecycle remain separate contracts",
      async () => {
        const custom =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        expect(
          workspaceRuntimeOwner.getRuntime(
            reversed,
          ),
        ).toBe(custom)

        expect(
          workspaceRuntimeOwner.getRuntime(
            rotated,
          ),
        ).toBe(custom)

        workspaceRuntimeOwner.reset()

        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const platformCanonical =
          workspaceRuntimeOwner.peek()

        expect(
          platformCanonical,
        ).not.toBeNull()

        expect(
          platformCanonical,
        ).not.toBe(custom)

        await runtime.stop()
      },
    )
  },
)
TEST

echo "✓ repaired lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-configuration-order-lifecycle-repair.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE REPAIRED VERIFICATION"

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

echo "✓ temporary repaired harness removed"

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
echo "[8/9] FINAL OWNERSHIP + RUNTIME GATES"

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
echo " PATCH000.73R RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $TSC_PRE_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Position index refs       : $ORDER_INDEX_REFS"
echo "ID lookup refs            : $ID_LOOKUP_REFS"
echo "Conflict guard refs       : $CONFLICT_REFS"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

PASS=1

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TEST_COUNT" -eq 10 ] &&
   [ "$VITEST_EXIT" -eq 0 ] &&
   [ "$TSC_ERRORS" -eq 0 ] &&
   [ "$BUILD_EXIT" -eq 0 ] &&
   [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ] &&
   [ "$ENGINE_RESET_REFS" -eq 0 ] &&
   [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  PASS=0
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 REPAIRED TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS, FOUND $TEST_COUNT"
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ REPAIRED ORDER LIFECYCLE TESTS PASS"
else
  echo "⚠ REPAIRED ORDER LIFECYCLE TESTS FAILED"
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

if [ "$PASS" -eq 0 ]; then
  echo "========================================"
  echo "✓ PATCH000.73R SUCCESS"
  echo
  echo "ORDER IDENTITY      : VERIFIED"
  echo "REORDERED CONFIG    : REUSED"
  echo "PLATFORM DEFAULTS   : VERIFIED"
  echo "PLATFORM RESTART    : VERIFIED"
  echo "CONFLICT BOUNDARY   : VERIFIED"
  echo "RUNTIME IDENTITY    : PRESERVED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.73R FAILED"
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

if [ "$PASS" -eq 0 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH000.74 — WORKSPACE CONFIGURATION DUPLICATE ID CONTRACT"
fi

echo
echo "========================================"
echo " PATCH000.73R SELESAI"
echo "========================================"

exit "$PASS"
