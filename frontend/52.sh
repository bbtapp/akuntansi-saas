#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.52 — WORKSPACE PROVIDER HARDENING"
echo "========================================"

OUT="/tmp/patch00052"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-hardening.test.tsx"

PROVIDER_FILE="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

rm -rf "$OUT"
mkdir -p "$OUT"

echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_BEFORE=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_BEFORE" ] ||
  HTTP_BEFORE="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_BEFORE"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo "ERROR: dirty TypeScript baseline"
  cat "$OUT/tsc-before.log"
  exit 1
fi


echo
echo "[2/8] PROVIDER CONTRACT AUDIT"

if [ ! -f "$PROVIDER_FILE" ]; then
  echo "ERROR: WorkspaceProvider missing"
  exit 1
fi

REGISTRY_REFS=$(
  grep -c 'new WorkspaceRegistry' \
    "$PROVIDER_FILE" || true
)

SERVICE_REFS=$(
  grep -c 'new WorkspaceService' \
    "$PROVIDER_FILE" || true
)

DEFAULT_REFS=$(
  grep -c 'workspaces = defaultWorkspaces' \
    "$PROVIDER_FILE" || true
)

CONTEXT_OPEN_REFS=$(
  grep -c '<WorkspaceContext.Provider' \
    "$PROVIDER_FILE" || true
)

CONTEXT_CLOSE_REFS=$(
  grep -c '</WorkspaceContext.Provider>' \
    "$PROVIDER_FILE" || true
)

echo "Registry refs        : $REGISTRY_REFS"
echo "Service refs         : $SERVICE_REFS"
echo "Default config refs  : $DEFAULT_REFS"
echo "Context opening refs : $CONTEXT_OPEN_REFS"
echo "Context closing refs : $CONTEXT_CLOSE_REFS"


echo
echo "[3/8] CREATE HARDENING HARNESS"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'EOF'
// @vitest-environment jsdom

import {
  StrictMode,
  type PropsWithChildren,
} from "react"

import {
  act,
  cleanup,
  renderHook,
} from "@testing-library/react"

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import type {
  Workspace,
} from "../contracts"

import {
  useWorkspace,
} from "../hooks"

import {
  WorkspaceProvider,
} from "../providers"

afterEach(() => {
  cleanup()
})

describe(
  "WorkspaceProvider hardening",
  () => {
    it(
      "provides default workspace",
      () => {
        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceProvider>
              {children}
            </WorkspaceProvider>
          )
        }

        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        expect(
          result.current.workspaces,
        ).toHaveLength(1)

        expect(
          result.current.workspaces[0]?.id,
        ).toBe("default")
      },
    )

    it(
      "rejects duplicate workspace ids",
      () => {
        const workspaces:
          readonly Workspace[] = [
            {
              id: "duplicate",
              name: "First",
              enabled: true,
            },
            {
              id: "duplicate",
              name: "Second",
              enabled: true,
            },
          ]

        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceProvider
              workspaces={workspaces}
            >
              {children}
            </WorkspaceProvider>
          )
        }

        expect(
          () =>
            renderHook(
              () => useWorkspace(),
              {
                wrapper: Wrapper,
              },
            ),
        ).toThrow(
          "Workspace already registered: duplicate",
        )
      },
    )

    it(
      "rejects unknown initial workspace",
      () => {
        const workspaces:
          readonly Workspace[] = [
            {
              id: "alpha",
              name: "Alpha",
              enabled: true,
            },
          ]

        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="missing"
            >
              {children}
            </WorkspaceProvider>
          )
        }

        expect(
          () =>
            renderHook(
              () => useWorkspace(),
              {
                wrapper: Wrapper,
              },
            ),
        ).toThrow(
          "Workspace not found: missing",
        )
      },
    )

    it(
      "rejects disabled initial workspace",
      () => {
        const workspaces:
          readonly Workspace[] = [
            {
              id: "disabled",
              name: "Disabled",
              enabled: false,
            },
          ]

        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="disabled"
            >
              {children}
            </WorkspaceProvider>
          )
        }

        expect(
          () =>
            renderHook(
              () => useWorkspace(),
              {
                wrapper: Wrapper,
              },
            ),
        ).toThrow(
          "Workspace disabled: disabled",
        )
      },
    )

    it(
      "rejects unknown selection",
      () => {
        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceProvider>
              {children}
            </WorkspaceProvider>
          )
        }

        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        expect(
          () => {
            act(() => {
              result.current
                .selectWorkspace("missing")
            })
          },
        ).toThrow(
          "Workspace not found: missing",
        )
      },
    )

    it(
      "rejects disabled selection",
      () => {
        const workspaces:
          readonly Workspace[] = [
            {
              id: "enabled",
              name: "Enabled",
              enabled: true,
            },
            {
              id: "disabled",
              name: "Disabled",
              enabled: false,
            },
          ]

        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceProvider
              workspaces={workspaces}
            >
              {children}
            </WorkspaceProvider>
          )
        }

        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        expect(
          () => {
            act(() => {
              result.current
                .selectWorkspace("disabled")
            })
          },
        ).toThrow(
          "Workspace disabled: disabled",
        )
      },
    )

    it(
      "switches active workspace",
      () => {
        const workspaces:
          readonly Workspace[] = [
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

        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="alpha"
            >
              {children}
            </WorkspaceProvider>
          )
        }

        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        expect(
          result.current
            .activeWorkspace?.id,
        ).toBe("alpha")

        act(() => {
          result.current
            .selectWorkspace("beta")
        })

        expect(
          result.current
            .activeWorkspace?.id,
        ).toBe("beta")
      },
    )

    it(
      "survives React StrictMode",
      () => {
        const workspaces:
          readonly Workspace[] = [
            {
              id: "alpha",
              name: "Alpha",
              enabled: true,
            },
          ]

        function Wrapper({
          children,
        }: PropsWithChildren) {
          return (
            <StrictMode>
              <WorkspaceProvider
                workspaces={workspaces}
                initialWorkspaceId="alpha"
              >
                {children}
              </WorkspaceProvider>
            </StrictMode>
          )
        }

        const { result } =
          renderHook(
            () => useWorkspace(),
            {
              wrapper: Wrapper,
            },
          )

        expect(
          result.current.workspaces,
        ).toHaveLength(1)

        expect(
          result.current
            .activeWorkspace?.id,
        ).toBe("alpha")
      },
    )
  },
)
EOF

echo "✓ hardening harness created"


echo
echo "[4/8] TEST DISCOVERY"

LIST_EXIT=0

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1 ||
  LIST_EXIT=$?

cat "$OUT/list.log"

DISCOVERED=$(
  grep -c \
    'workspace-provider-hardening.test.tsx >' \
    "$OUT/list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"


echo
echo "[5/8] EXECUTE HARDENING TESTS"

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  > "$OUT/vitest.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"


echo
echo "[6/8] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

rmdir "$TEST_DIR" \
  2>/dev/null || true

echo "✓ temporary harness removed"


echo
echo "[7/8] ENGINEERING GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc-after.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-after.log" || true
)

BUILD_EXIT=0

npm run build \
  > "$OUT/build.log" 2>&1 ||
  BUILD_EXIT=$?

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

ENGINE_DOMAIN_IMPORTS=0

if [ -f "$ENGINE_FILE" ]; then
  ENGINE_DOMAIN_IMPORTS=$(
    grep -c -E \
      'shared/workspace|shared/workspaces|@/workspaces' \
      "$ENGINE_FILE" \
      2>/dev/null || true
  )
fi

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    src/main.tsx \
    2>/dev/null || true
)

echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Engine domain imports  : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs: $MAIN_WORKSPACE_REFS"


echo
echo "[8/8] RESULT"
echo
echo "========================================"
echo " PATCH000.52 RESULT"
echo "========================================"

echo "Test discovery exit    : $LIST_EXIT"
echo "Tests discovered       : $DISCOVERED"
echo "Test execution exit    : $TEST_EXIT"
echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo
echo "Registry refs          : $REGISTRY_REFS"
echo "Service refs           : $SERVICE_REFS"
echo "Default config refs    : $DEFAULT_REFS"
echo "Context opening refs   : $CONTEXT_OPEN_REFS"
echo "Context closing refs   : $CONTEXT_CLOSE_REFS"
echo "Engine domain imports  : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs: $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$DISCOVERED" -eq 8 ] &&
  echo "✓ 8 HARDENING TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 8 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ PROVIDER HARDENING TESTS PASS" ||
  echo "⚠ PROVIDER HARDENING TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ PROVIDER STILL NOT ROOT-WIRED" ||
  echo "⚠ ROOT INTEGRATION DETECTED"


if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$DISCOVERED" -eq 8 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$REGISTRY_REFS" -eq 1 ] && \
  [ "$SERVICE_REFS" -eq 1 ] && \
  [ "$DEFAULT_REFS" -eq 1 ] && \
  [ "$CONTEXT_OPEN_REFS" -eq 1 ] && \
  [ "$CONTEXT_CLOSE_REFS" -eq 1 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$MAIN_WORKSPACE_REFS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.52 SUCCESS"
  echo
  echo "WORKSPACE PROVIDER : HARDENED"
  echo "STRICTMODE         : VERIFIED"
  echo "DOMAIN GUARDS      : VERIFIED"
  echo "ROOT INTEGRATION   : NOT STARTED"
  echo "ENGINE INTEGRATION : NOT STARTED"
  echo "========================================"
fi

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.52 SELESAI"
echo "========================================"
