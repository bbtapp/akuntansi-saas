#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.77 — WORKSPACE RUNTIME CONSTRUCTION LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00077"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-runtime-construction-lifecycle.test.ts"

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
echo "[2/9] ATOMIC COMMIT CONTRACT AUDIT"

CONFIG_PREP_LINE=$(
  grep -n \
    'const configuration =' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

RUNTIME_BUILD_LINE=$(
  grep -n \
    'new WorkspaceRuntime' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

CONFIG_COMMIT_LINE=$(
  grep -n \
    'this.configuration =' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

RUNTIME_COMMIT_LINE=$(
  grep -n \
    'this.runtime =' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

ORDER_OK=0

if
  [ -n "$CONFIG_PREP_LINE" ] &&
  [ -n "$RUNTIME_BUILD_LINE" ] &&
  [ -n "$CONFIG_COMMIT_LINE" ] &&
  [ -n "$RUNTIME_COMMIT_LINE" ] &&
  [ "$CONFIG_PREP_LINE" -lt "$RUNTIME_BUILD_LINE" ] &&
  [ "$RUNTIME_BUILD_LINE" -lt "$CONFIG_COMMIT_LINE" ] &&
  [ "$CONFIG_COMMIT_LINE" -lt "$RUNTIME_COMMIT_LINE" ]
then
  ORDER_OK=1
fi

echo "Configuration prepare : ${CONFIG_PREP_LINE:-NONE}"
echo "Runtime construction  : ${RUNTIME_BUILD_LINE:-NONE}"
echo "Configuration commit  : ${CONFIG_COMMIT_LINE:-NONE}"
echo "Runtime commit        : ${RUNTIME_COMMIT_LINE:-NONE}"

if [ "$ORDER_OK" -eq 1 ]; then
  echo "Atomic commit order   : VERIFIED"
else
  echo "Atomic commit order   : FAILED"
fi

echo
echo "[3/9] OWNERSHIP CONTRACT AUDIT"

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" || true
)

ENGINE_RESET=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" || true
)

ROOT_CONSTRUCTION=$(
  grep -c \
    'new WorkspaceRuntime\|new WorkspaceRegistry\|new WorkspaceService' \
    "$ROOT" || true
)

echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs   : $ENGINE_RESET"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Root domain construction  : $ROOT_CONSTRUCTION"

echo
echo "[4/9] CREATE LIFECYCLE HARNESS"

cat > "$TEST_FILE" <<'TEST'
import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  PlatformBootstrap,
  defaultManifests,
} from "../../platform/bootstrap"

import {
  PlatformRuntime,
} from "../../platform/runtime"

import type {
  Workspace,
} from "../contracts"

import {
  defaultWorkspaces,
} from "../config"

import {
  WorkspaceRuntimeOwner,
  workspaceRuntimeOwner,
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

const duplicate:
  readonly Workspace[] = [
    alpha,
    {
      id: "alpha",
      name: "Duplicate Alpha",
      enabled: true,
    },
  ]

const valid:
  readonly Workspace[] = [
    alpha,
    beta,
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
  "Workspace runtime construction lifecycle",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "failed isolated construction leaves owner recoverable",
      () => {
        const owner =
          new WorkspaceRuntimeOwner()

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

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          owner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "canonical platform start constructs workspace runtime",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        expect(
          runtime?.service.list(),
        ).toEqual(
          defaultWorkspaces,
        )

        await platform.stop()
      },
    )

    it(
      "platform stop preserves canonical workspace runtime",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        await platform.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "platform restart preserves runtime identity",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const first =
          workspaceRuntimeOwner.peek()

        expect(first).not.toBeNull()

        await platform.stop()
        await platform.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(first)

        await platform.stop()
      },
    )

    it(
      "workspace selection survives platform restart",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces[0]

        expect(workspace).toBeDefined()

        runtime!.service.select(
          workspace!.id,
        )

        await platform.stop()
        await platform.start()

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe(
          workspace!.id,
        )

        await platform.stop()
      },
    )

    it(
      "equivalent configuration reuses platform runtime",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        const equivalent =
          [...defaultWorkspaces]
            .reverse()
            .map(
              workspace => ({
                ...workspace,
              }),
            )

        expect(
          workspaceRuntimeOwner.getRuntime(
            equivalent,
          ),
        ).toBe(canonical)

        await platform.stop()
      },
    )

    it(
      "conflicting configuration cannot replace platform runtime",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        const conflict:
          readonly Workspace[] = [
            ...defaultWorkspaces,
            {
              id: "__conflict__",
              name: "Conflict",
              enabled: true,
            },
          ]

        expect(
          () =>
            workspaceRuntimeOwner.getRuntime(
              conflict,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await platform.stop()
      },
    )

    it(
      "rejected conflict preserves canonical selection",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        const workspace =
          defaultWorkspaces[0]

        expect(workspace).toBeDefined()

        runtime!.service.select(
          workspace!.id,
        )

        const conflict:
          readonly Workspace[] = [
            {
              id: "__other__",
              name: "Other",
              enabled: true,
            },
          ]

        expect(
          () =>
            workspaceRuntimeOwner.getRuntime(
              conflict,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          runtime!.service
            .getActive()
            ?.id,
        ).toBe(
          workspace!.id,
        )

        await platform.stop()
      },
    )

    it(
      "overlapping stop and restart preserves canonical runtime",
      async () => {
        const platform =
          createPlatformRuntime()

        await platform.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        const stop =
          platform.stop()

        const restart =
          platform.start()

        await Promise.all([
          stop,
          restart,
        ])

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          platform.isStarted,
        ).toBe(true)

        await platform.stop()
      },
    )

    it(
      "reset releases canonical identity for clean platform reconstruction",
      async () => {
        const firstPlatform =
          createPlatformRuntime()

        await firstPlatform.start()

        const first =
          workspaceRuntimeOwner.peek()

        expect(first).not.toBeNull()

        await firstPlatform.stop()

        workspaceRuntimeOwner.reset()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBeNull()

        const secondPlatform =
          createPlatformRuntime()

        await secondPlatform.start()

        const second =
          workspaceRuntimeOwner.peek()

        expect(second).not.toBeNull()
        expect(second).not.toBe(first)

        await secondPlatform.stop()
      },
    )
  },
)
TEST

echo "✓ lifecycle harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-runtime-construction-lifecycle.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE LIFECYCLE VERIFICATION"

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

echo "✓ temporary lifecycle harness removed"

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
echo " PATCH000.77 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $TSC_PRE_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Atomic commit order       : $ORDER_OK"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs   : $ENGINE_RESET"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Root domain construction  : $ROOT_CONSTRUCTION"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"

echo
echo "----------------------------------------"

if [ "$ORDER_OK" -eq 1 ]; then
  echo "✓ ATOMIC COMMIT ORDER VERIFIED"
else
  echo "⚠ ATOMIC COMMIT ORDER FAILED"
fi

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS, FOUND $TEST_COUNT"
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ CONSTRUCTION LIFECYCLE TESTS PASS"
else
  echo "⚠ CONSTRUCTION LIFECYCLE TESTS FAILED"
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

[ "$ORDER_OK" -eq 1 ] || SUCCESS=0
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
  echo "✓ PATCH000.77 SUCCESS"
  echo
  echo "ATOMIC COMMIT     : LIFECYCLE VERIFIED"
  echo "FAILED BUILD      : RECOVERABLE"
  echo "PLATFORM START    : VERIFIED"
  echo "PLATFORM STOP     : VERIFIED"
  echo "PLATFORM RESTART  : VERIFIED"
  echo "RUNTIME IDENTITY  : PRESERVED"
  echo "SELECTION STATE   : PRESERVED"
  echo "CONFLICT GUARD    : PRESERVED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.77 FAILED"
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

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.78 — WORKSPACE CONFIGURATION SNAPSHOT CONTRACT"

echo
echo "========================================"
echo " PATCH000.77 SELESAI"
echo "========================================"

exit 0
