#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.73 — WORKSPACE CONFIGURATION ORDER LIFECYCLE VERIFICATION"
echo "========================================"

LOG_DIR="/tmp/patch00073"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-order-lifecycle.test.tsx"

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
  grep -c "error TS" \
    "$LOG_DIR/tsc-pre.log" \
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
echo "[2/9] ORDER + OWNERSHIP CONTRACT AUDIT"

POSITION_INDEX_REFS=$(
  grep -c 'right\[index\]' \
    "$OWNER" \
    2>/dev/null || true
)

ID_LOOKUP_REFS=$(
  grep -c 'rightById' \
    "$OWNER" \
    2>/dev/null || true
)

CONFLICT_GUARD_REFS=$(
  grep -c \
    'Workspace runtime configuration conflict' \
    "$OWNER" \
    2>/dev/null || true
)

ENGINE_GET_RUNTIME_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)

PROVIDER_GET_RUNTIME_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" \
    2>/dev/null || true
)

echo "Position index refs       : $POSITION_INDEX_REFS"
echo "ID lookup refs            : $ID_LOOKUP_REFS"
echo "Conflict guard refs       : $CONFLICT_GUARD_REFS"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME_REFS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME_REFS"

echo
echo "[3/9] CREATE LIFECYCLE HARNESS"

cat > "$TEST_FILE" <<'TS'
// @vitest-environment jsdom

import {
  StrictMode,
} from "react"

import {
  act,
  render,
} from "@testing-library/react"

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  defaultManifests,
  PlatformBootstrap,
  PlatformRuntime,
} from "../../platform"

import type {
  Workspace,
} from "../contracts"

import {
  useWorkspace,
} from "../hooks"

import {
  WorkspaceProvider,
} from "../providers"

import {
  workspaceRuntimeOwner,
} from "../runtime"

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

const canonicalWorkspaces:
  readonly Workspace[] = [
    workspaceA,
    workspaceB,
    workspaceC,
  ]

const reversedWorkspaces:
  readonly Workspace[] = [
    { ...workspaceC },
    { ...workspaceB },
    { ...workspaceA },
  ]

const rotatedWorkspaces:
  readonly Workspace[] = [
    { ...workspaceB },
    { ...workspaceC },
    { ...workspaceA },
  ]

function createPlatformRuntime() {
  const bootstrap =
    new PlatformBootstrap()

  bootstrap.registerMany(
    defaultManifests,
  )

  return new PlatformRuntime(
    bootstrap,
  )
}

function Probe() {
  const {
    workspaces,
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <span data-testid="ids">
        {workspaces
          .map(workspace => workspace.id)
          .join(",")}
      </span>

      <span data-testid="active">
        {activeWorkspace?.id ?? "null"}
      </span>

      <button
        type="button"
        onClick={() =>
          selectWorkspace("b")
        }
      >
        select-b
      </button>
    </div>
  )
}

describe(
  "Workspace configuration order lifecycle",
  () => {
    afterEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "provider reuses canonical runtime with reversed configuration",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            canonicalWorkspaces,
          )

        const view =
          render(
            <WorkspaceProvider
              workspaces={reversedWorkspaces}
            >
              <Probe />
            </WorkspaceProvider>,
          )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          view.getByTestId("ids")
            .textContent,
        ).toBe("a,b,c")

        view.unmount()
      },
    )

    it(
      "provider reuses canonical runtime with rotated configuration",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            canonicalWorkspaces,
          )

        const view =
          render(
            <WorkspaceProvider
              workspaces={rotatedWorkspaces}
            >
              <Probe />
            </WorkspaceProvider>,
          )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        view.unmount()
      },
    )

    it(
      "platform engine reuses runtime established by reordered provider configuration",
      async () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            reversedWorkspaces,
          )

        const runtime =
          createPlatformRuntime()

        await runtime.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "reordered configuration survives React StrictMode",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            canonicalWorkspaces,
          )

        const view =
          render(
            <StrictMode>
              <WorkspaceProvider
                workspaces={
                  reversedWorkspaces
                }
              >
                <Probe />
              </WorkspaceProvider>
            </StrictMode>,
          )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        view.unmount()
      },
    )

    it(
      "workspace selection survives reordered provider remount",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            canonicalWorkspaces,
          )

        canonical.service.select("b")

        const first =
          render(
            <WorkspaceProvider
              workspaces={reversedWorkspaces}
            >
              <Probe />
            </WorkspaceProvider>,
          )

        expect(
          first.getByTestId("active")
            .textContent,
        ).toBe("b")

        first.unmount()

        const second =
          render(
            <WorkspaceProvider
              workspaces={rotatedWorkspaces}
            >
              <Probe />
            </WorkspaceProvider>,
          )

        expect(
          second.getByTestId("active")
            .textContent,
        ).toBe("b")

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        second.unmount()
      },
    )

    it(
      "platform stop and restart preserves reordered configuration identity",
      async () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            reversedWorkspaces,
          )

        const runtime =
          createPlatformRuntime()

        await runtime.start()
        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "selection survives platform restart after reordered configuration",
      async () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            rotatedWorkspaces,
          )

        canonical.service.select("b")

        const runtime =
          createPlatformRuntime()

        await runtime.start()
        await runtime.stop()
        await runtime.start()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        expect(
          canonical.service.getActive()?.id,
        ).toBe("b")

        await runtime.stop()
      },
    )

    it(
      "conflicting configuration is rejected after reordered reuse",
      () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            canonicalWorkspaces,
          )

        const reordered =
          workspaceRuntimeOwner.getRuntime(
            reversedWorkspaces,
          )

        expect(reordered).toBe(canonical)

        expect(() =>
          workspaceRuntimeOwner.getRuntime([
            workspaceC,
            {
              ...workspaceB,
              enabled: false,
            },
            workspaceA,
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "overlapping platform stop and restart preserves reordered identity",
      async () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            reversedWorkspaces,
          )

        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const stop =
          runtime.stop()

        const restart =
          runtime.start()

        await Promise.all([
          stop,
          restart,
        ])

        expect(runtime.isStarted).toBe(true)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "provider and engine converge after reordered lifecycle",
      async () => {
        const canonical =
          workspaceRuntimeOwner.getRuntime(
            rotatedWorkspaces,
          )

        const runtime =
          createPlatformRuntime()

        await runtime.start()

        let view:
          ReturnType<typeof render>

        await act(async () => {
          view =
            render(
              <WorkspaceProvider
                workspaces={
                  reversedWorkspaces
                }
              >
                <Probe />
              </WorkspaceProvider>,
            )
        })

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        view!.unmount()

        await runtime.stop()
      },
    )
  },
)
TS

echo "✓ lifecycle verification harness created"

echo
echo "[4/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1
LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-configuration-order-lifecycle.test.tsx' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[5/9] EXECUTE LIFECYCLE VERIFICATION"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1
VITEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $VITEST_EXIT"

echo
echo "[6/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"
echo "✓ temporary lifecycle harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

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

ENGINE_RESET_FINAL=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E -c \
    'new (WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$ROOT" \
    2>/dev/null || true
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_FINAL"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.73 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Position index refs       : $POSITION_INDEX_REFS"
echo "ID lookup refs            : $ID_LOOKUP_REFS"
echo "Conflict guard refs       : $CONFLICT_GUARD_REFS"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME_REFS"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_FINAL"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

FAILED=0

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 10 ]; then
  echo "✓ 10 LIFECYCLE TESTS DISCOVERED"
else
  echo "⚠ LIFECYCLE TEST DISCOVERY FAILED"
  FAILED=1
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ ORDER LIFECYCLE TESTS PASS"
else
  echo "⚠ ORDER LIFECYCLE TESTS FAILED"
  FAILED=1
fi

if [ "$POSITION_INDEX_REFS" -eq 0 ] &&
   [ "$ID_LOOKUP_REFS" -gt 0 ]; then
  echo "✓ ORDER-INSENSITIVE IDENTITY PRESERVED"
else
  echo "⚠ ORDER IDENTITY CONTRACT CHANGED"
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

if [ "$ENGINE_RESET_FINAL" -eq 0 ]; then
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
if [ "$FAILED" -eq 0 ]; then
  echo "========================================"
  echo "✓ PATCH000.73 SUCCESS"
  echo
  echo "ORDER IDENTITY    : LIFECYCLE VERIFIED"
  echo "REORDERED CONFIG  : REUSED"
  echo "PROVIDER / ENGINE : CONVERGED"
  echo "STRICTMODE        : VERIFIED"
  echo "PLATFORM RESTART  : VERIFIED"
  echo "SELECTION STATE   : PRESERVED"
  echo "CONFLICT GUARD    : PRESERVED"
  echo "RUNTIME IDENTITY  : PRESERVED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.73 FAILED"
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
echo "PATCH000.74 — WORKSPACE CONFIGURATION DUPLICATE ID CONTRACT"

echo
echo "========================================"
echo " PATCH000.73 SELESAI"
echo "========================================"

exit "$FAILED"
