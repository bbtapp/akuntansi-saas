#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.70 — WORKSPACE CONFIGURATION IDENTITY LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00070"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-identity-lifecycle.test.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/pre-tsc.log" \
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
echo "[2/9] LIFECYCLE CONTRACT AUDIT"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
BOOTSTRAP="src/shared/platform/bootstrap/PlatformBootstrap.ts"
RUNTIME="src/shared/platform/runtime/PlatformRuntime.ts"

OWNER_GUARD=$(
  grep -c \
    'Workspace runtime configuration conflict' \
    "$OWNER" \
    2>/dev/null || true
)

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" \
    2>/dev/null || true
)

BOOTSTRAP_INITIALIZE=$(
  grep -c \
    'manager.initializeAll' \
    "$BOOTSTRAP" \
    2>/dev/null || true
)

RUNTIME_START=$(
  grep -c \
    'bootstrap.initialize' \
    "$RUNTIME" \
    2>/dev/null || true
)

echo "Owner conflict guard      : $OWNER_GUARD"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Bootstrap initialize refs : $BOOTSTRAP_INITIALIZE"
echo "Runtime start refs        : $RUNTIME_START"

echo
echo "[3/9] CREATE LIFECYCLE HARNESS"

cat > "$TEST_FILE" <<'EOF'
// @vitest-environment jsdom

import {
  StrictMode,
} from "react"

import {
  cleanup,
  render,
} from "@testing-library/react"

import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  CoreEngine,
  WorkspaceEngine,
} from "../../platform/engines"

import {
  PlatformBootstrap,
} from "../../platform/bootstrap"

import {
  PlatformRuntime,
} from "../../platform/runtime"

import type {
  EngineManifest,
} from "../../platform/manifests"

import {
  defaultWorkspaces,
  WorkspaceProvider,
  workspaceRuntimeOwner,
} from "../index"

import type {
  Workspace,
} from "../contracts"

function createPlatform() {
  const workspaceEngine =
    new WorkspaceEngine()

  const manifests:
    EngineManifest[] = [
      {
        id: "core",
        name: "Core Engine",
        version: "1.0.0",
        description:
          "Test core lifecycle engine",
        enabled: true,
        dependsOn: [],
        engine: new CoreEngine(),
      },
      {
        id: "workspace",
        name: "Workspace Engine",
        version: "1.0.0",
        description:
          "Test workspace lifecycle engine",
        enabled: true,
        dependsOn: [
          "core",
        ],
        engine: workspaceEngine,
      },
    ]

  const bootstrap =
    new PlatformBootstrap()

  bootstrap.registerMany(
    manifests,
  )

  return {
    runtime:
      new PlatformRuntime(
        bootstrap,
      ),
    workspaceEngine,
  }
}

const conflictingWorkspaces:
  readonly Workspace[] = [
    {
      id: "conflict",
      name: "Conflict Workspace",
      enabled: true,
    },
  ]

describe(
  "Workspace configuration identity lifecycle",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      cleanup()
      workspaceRuntimeOwner.reset()
    })

    it(
      "engine first establishes canonical runtime and provider reuses it",
      async () => {
        const {
          runtime,
          workspaceEngine,
        } = createPlatform()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        expect(
          workspaceEngine.workspaceRuntime,
        ).toBe(canonical)

        render(
          <WorkspaceProvider>
            <div>application</div>
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "provider first establishes canonical runtime and engine reuses it",
      async () => {
        render(
          <WorkspaceProvider>
            <div>application</div>
          </WorkspaceProvider>,
        )

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        const {
          runtime,
          workspaceEngine,
        } = createPlatform()

        await runtime.start()

        expect(
          workspaceEngine.workspaceRuntime,
        ).toBe(canonical)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "equivalent configuration survives React StrictMode",
      () => {
        render(
          <StrictMode>
            <WorkspaceProvider>
              <div>application</div>
            </WorkspaceProvider>
          </StrictMode>,
        )

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        expect(
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces.map(
              workspace => ({
                ...workspace,
              }),
            ),
          ),
        ).toBe(canonical)
      },
    )

    it(
      "platform stop preserves canonical configuration identity",
      async () => {
        const {
          runtime,
        } = createPlatform()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        await runtime.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          workspaceRuntimeOwner.getRuntime(
            defaultWorkspaces,
          ),
        ).toBe(canonical)
      },
    )

    it(
      "platform restart preserves canonical runtime identity",
      async () => {
        const {
          runtime,
          workspaceEngine,
        } = createPlatform()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          workspaceEngine.workspaceRuntime,
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "workspace selection survives platform restart",
      async () => {
        const {
          runtime,
        } = createPlatform()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        canonical!.service.select(
          "default",
        )

        expect(
          canonical!.service.getActive()?.id,
        ).toBe("default")

        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("default")

        await runtime.stop()
      },
    )

    it(
      "conflicting configuration is rejected without replacing canonical runtime",
      async () => {
        const {
          runtime,
        } = createPlatform()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        expect(
          () =>
            workspaceRuntimeOwner.getRuntime(
              conflictingWorkspaces,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          canonical!.service.get(
            "default",
          ),
        ).toBeDefined()

        expect(
          canonical!.service.get(
            "conflict",
          ),
        ).toBeUndefined()

        await runtime.stop()
      },
    )

    it(
      "engine and provider still converge after rejected conflict",
      async () => {
        const {
          runtime,
          workspaceEngine,
        } = createPlatform()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        expect(
          () =>
            workspaceRuntimeOwner.getRuntime(
              conflictingWorkspaces,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        render(
          <WorkspaceProvider>
            <div>application</div>
          </WorkspaceProvider>,
        )

        expect(
          workspaceEngine.workspaceRuntime,
        ).toBe(canonical)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "overlapping stop and restart preserves configuration identity",
      async () => {
        const {
          runtime,
          workspaceEngine,
        } = createPlatform()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        const stop =
          runtime.stop()

        const restart =
          runtime.start()

        await Promise.all([
          stop,
          restart,
        ])

        expect(
          runtime.isStarted,
        ).toBe(true)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          workspaceEngine.workspaceRuntime,
        ).toBe(canonical)

        await runtime.stop()
      },
    )
  },
)
EOF

echo "✓ lifecycle verification harness created"

echo
echo "[4/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/test-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/test-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-configuration-identity-lifecycle.test.tsx' \
    "$LOG_DIR/test-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[5/9] EXECUTE LIFECYCLE VERIFICATION"

npx vitest run \
  "$TEST_FILE" \
  --environment jsdom \
  --reporter verbose \
  > "$LOG_DIR/test.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/test.log"

echo
echo "Vitest exit : $TEST_EXIT"

echo
echo "[6/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

echo "✓ temporary lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1

TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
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
    -h \
    'new WorkspaceRuntime(' \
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
    -h \
    'new WorkspaceRegistry(' \
    src/shared/workspace \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -h \
    'new WorkspaceService(' \
    src/shared/workspace \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

ENGINE_RESET_REFS=$(
  grep -R \
    --include='WorkspaceEngine.ts' \
    -h \
    'workspaceRuntimeOwner.reset' \
    src/shared/platform \
    2>/dev/null |
    wc -l |
    tr -d ' '
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c -E \
    'new WorkspaceRuntime|new WorkspaceRegistry|new WorkspaceService' \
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
echo " PATCH000.70 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Owner conflict guard      : $OWNER_GUARD"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Bootstrap initialize refs : $BOOTSTRAP_INITIALIZE"
echo "Runtime start refs        : $RUNTIME_START"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 9 ]; then
  echo "✓ 9 LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ LIFECYCLE TEST DISCOVERY FAILED"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ CONFIGURATION LIFECYCLE TESTS PASS"
else
  echo "⚠ CONFIGURATION LIFECYCLE TESTS FAILED"
fi

if [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT DIRTY"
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

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION PATH CHANGED"
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
fi

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 9 ] &&
   [ "$TEST_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ] &&
   [ "$BUILD_EXIT" -eq 0 ] &&
   [ "$DEV_HTTP" = "200" ] &&
   [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ] &&
   [ "$ENGINE_RESET_REFS" -eq 0 ] &&
   [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then

  echo
  echo "========================================"
  echo "✓ PATCH000.70 SUCCESS"
  echo
  echo "CONFIG IDENTITY : LIFECYCLE VERIFIED"
  echo "ENGINE FIRST    : VERIFIED"
  echo "PROVIDER FIRST  : VERIFIED"
  echo "STRICTMODE      : VERIFIED"
  echo "PLATFORM RESTART: VERIFIED"
  echo "CONFLICT GUARD  : VERIFIED"
  echo "RUNTIME IDENTITY: PRESERVED"
  echo "========================================"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.70 FAILED"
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
echo "PATCH000.71 — WORKSPACE CONFIGURATION ORDER SEMANTICS"

echo
echo "========================================"
echo " PATCH000.70 SELESAI"
echo "========================================"

exit 0
