#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.51 — WORKSPACE PROVIDER FOUNDATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.51"
OUT="/tmp/patch00051"

PROVIDER_FILE="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
PROVIDER_INDEX="src/shared/workspace/providers/WorkspaceProvider/index.ts"
PROVIDERS_INDEX="src/shared/workspace/providers/index.ts"
ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

rm -rf "$OUT"

mkdir -p \
  "$OUT" \
  "$BACKUP/providers/WorkspaceProvider"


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
  echo
  echo "ERROR: dirty TypeScript baseline"
  cat "$OUT/tsc-before.log"
  exit 1
fi


echo
echo "[2/8] BACKUP"

for file in \
  "$PROVIDER_FILE" \
  "$PROVIDER_INDEX" \
  "$PROVIDERS_INDEX"
do
  if [ -f "$file" ]; then
    target="$BACKUP/${file#src/shared/workspace/}"

    mkdir -p "$(dirname "$target")"
    cp "$file" "$target"

    echo "✓ backup $file"
  fi
done


echo
echo "[3/8] BUILD WORKSPACE PROVIDER"

cat > "$PROVIDER_FILE" <<'EOF'
import {
  useCallback,
  useMemo,
  useState,
} from "react"

import {
  defaultWorkspaces,
} from "../../config"

import {
  WorkspaceContext,
} from "../../context"

import type {
  Workspace,
  WorkspaceContextValue,
  WorkspaceProviderProps,
} from "../../contracts"

import {
  WorkspaceRegistry,
} from "../../registry"

import {
  WorkspaceService,
} from "../../services"

export function WorkspaceProvider({
  children,
  workspaces = defaultWorkspaces,
  initialWorkspaceId,
}: WorkspaceProviderProps) {
  const service =
    useMemo(
      () => {
        const registry =
          new WorkspaceRegistry()

        for (const workspace of workspaces) {
          registry.register(workspace)
        }

        return new WorkspaceService(
          registry,
        )
      },
      [workspaces],
    )

  const [
    activeWorkspace,
    setActiveWorkspace,
  ] = useState<Workspace | null>(
    () => {
      if (!initialWorkspaceId) {
        return null
      }

      return service.select(
        initialWorkspaceId,
      )
    },
  )

  const selectWorkspace =
    useCallback(
      (
        workspaceId: string,
      ) => {
        setActiveWorkspace(
          service.select(
            workspaceId,
          ),
        )
      },
      [service],
    )

  const value =
    useMemo<WorkspaceContextValue>(
      () => ({
        workspaces:
          service.list(),
        activeWorkspace,
        selectWorkspace,
      }),
      [
        service,
        activeWorkspace,
        selectWorkspace,
      ],
    )

  return (
    <WorkspaceContext.Provider
      value={value}
    >
      {children}
    </WorkspaceContext.Provider>
  )
}
EOF

cat > "$PROVIDER_INDEX" <<'EOF'
export * from "./WorkspaceProvider"
EOF

cat > "$PROVIDERS_INDEX" <<'EOF'
export * from "./WorkspaceProvider"
EOF

echo "✓ WorkspaceProvider runtime created"
echo "✓ provider barrels created"


echo
echo "[4/8] PROVIDER CONTRACT AUDIT"

cat "$PROVIDER_FILE"

REGISTRY_REFS=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$PROVIDER_FILE" || true
)

SERVICE_REFS=$(
  grep -c \
    'new WorkspaceService' \
    "$PROVIDER_FILE" || true
)

DEFAULT_CONFIG_REFS=$(
  grep -c \
    'workspaces = defaultWorkspaces' \
    "$PROVIDER_FILE" || true
)

CONTEXT_PROVIDER_REFS=$(
  grep -c \
    'WorkspaceContext.Provider' \
    "$PROVIDER_FILE" || true
)

EMPTY_PROVIDER_FILES=$(
  find src/shared/workspace/providers \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l
)

echo
echo "Registry refs        : $REGISTRY_REFS"
echo "Service refs         : $SERVICE_REFS"
echo "Default config refs  : $DEFAULT_CONFIG_REFS"
echo "Context provider refs: $CONTEXT_PROVIDER_REFS"
echo "Empty provider files : $EMPTY_PROVIDER_FILES"


echo
echo "[5/8] CREATE TEMPORARY PROVIDER TEST"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider.test.tsx"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'EOF'
// @vitest-environment jsdom

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  act,
  cleanup,
  renderHook,
} from "@testing-library/react"

import type {
  PropsWithChildren,
} from "react"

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
  "WorkspaceProvider runtime",
  () => {
    it(
      "provides default workspace config",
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

        const {
          result,
        } = renderHook(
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

        expect(
          result.current.activeWorkspace,
        ).toBeNull()
      },
    )

    it(
      "selects a workspace",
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
            >
              {children}
            </WorkspaceProvider>
          )
        }

        const {
          result,
        } = renderHook(
          () => useWorkspace(),
          {
            wrapper: Wrapper,
          },
        )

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
      "supports initial workspace",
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
              initialWorkspaceId="alpha"
            >
              {children}
            </WorkspaceProvider>
          )
        }

        const {
          result,
        } = renderHook(
          () => useWorkspace(),
          {
            wrapper: Wrapper,
          },
        )

        expect(
          result.current
            .activeWorkspace?.id,
        ).toBe("alpha")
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
          () => renderHook(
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
  },
)
EOF

echo "✓ temporary provider tests created"


echo
echo "[6/8] EXECUTE PROVIDER TESTS"

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  > "$OUT/vitest.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/vitest.log"

rm -f "$TEST_FILE"

rmdir "$TEST_DIR" \
  2>/dev/null || true

echo
echo "Vitest exit : $TEST_EXIT"


echo
echo "[7/8] TYPESCRIPT + BUILD + RUNTIME"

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

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$TSC_ERRORS" -ne 0 ]; then
  echo
  echo "===== TYPESCRIPT FAILURE ====="
  cat "$OUT/tsc-after.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  echo
  echo "===== BUILD FAILURE ====="
  tail -n 100 "$OUT/build.log"
fi


echo
echo "[8/8] ISOLATION + RESULT"

ENGINE_DOMAIN_IMPORTS=0

if [ -f "$ENGINE_FILE" ]; then
  ENGINE_DOMAIN_IMPORTS=$(
    grep -c -E \
      'shared/workspace|shared/workspaces|@/workspaces' \
      "$ENGINE_FILE" \
      2>/dev/null || true
  )
fi

[ -n "$ENGINE_DOMAIN_IMPORTS" ] ||
  ENGINE_DOMAIN_IMPORTS=0

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    src/main.tsx \
    2>/dev/null || true
)

echo
echo "========================================"
echo " PATCH000.51 RESULT"
echo "========================================"

echo "Pre TypeScript errors : $PRE_TSC_ERRORS"
echo "Test exit             : $TEST_EXIT"
echo "TypeScript errors     : $TSC_ERRORS"
echo "Build exit            : $BUILD_EXIT"
echo "Dev HTTP status       : $HTTP_STATUS"
echo
echo "Registry refs         : $REGISTRY_REFS"
echo "Service refs          : $SERVICE_REFS"
echo "Default config refs   : $DEFAULT_CONFIG_REFS"
echo "Context provider refs : $CONTEXT_PROVIDER_REFS"
echo "Empty provider files  : $EMPTY_PROVIDER_FILES"
echo "Engine domain imports : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs: $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ PROVIDER TESTS PASS" ||
  echo "⚠ PROVIDER TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$EMPTY_PROVIDER_FILES" -eq 0 ] &&
  echo "✓ WORKSPACE PROVIDER READY" ||
  echo "⚠ EMPTY PROVIDER FILES REMAIN"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ WORKSPACE PROVIDER NOT ROOT-WIRED" ||
  echo "⚠ WORKSPACE ROOT INTEGRATION DETECTED"


if \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$REGISTRY_REFS" -eq 1 ] && \
  [ "$SERVICE_REFS" -eq 1 ] && \
  [ "$DEFAULT_CONFIG_REFS" -eq 1 ] && \
  [ "$CONTEXT_PROVIDER_REFS" -eq 1 ] && \
  [ "$EMPTY_PROVIDER_FILES" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$MAIN_WORKSPACE_REFS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.51 SUCCESS"
  echo
  echo "WORKSPACE CONTRACTS : READY"
  echo "WORKSPACE REGISTRY  : READY"
  echo "WORKSPACE SERVICE   : READY"
  echo "WORKSPACE CONFIG    : READY"
  echo "WORKSPACE CONTEXT   : READY"
  echo "USEWORKSPACE        : READY"
  echo "WORKSPACE PROVIDER  : READY"
  echo "ROOT INTEGRATION    : NOT STARTED"
  echo "ENGINE INTEGRATION  : NOT STARTED"
  echo "========================================"

  echo
  echo "RUNTIME STACK:"
  echo
  echo "defaultWorkspaces"
  echo "       ↓"
  echo "WorkspaceRegistry"
  echo "       ↓"
  echo "WorkspaceService"
  echo "       ↓"
  echo "WorkspaceProvider"
  echo "       ↓"
  echo "WorkspaceContext"
  echo "       ↓"
  echo "useWorkspace()"

  echo
  echo "NEXT:"
  echo "PATCH000.52 — WORKSPACE PROVIDER HARDENING"
fi

echo
echo "NOT MODIFIED:"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  legacy workspace scaffolds"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.51 SELESAI"
echo "========================================"
