#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.58 — WORKSPACE PROVIDER SHARED RUNTIME MIGRATION"
echo "========================================"

OUT="/tmp/patch00058"
BACKUP=".patch-backups/PATCH000.58"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
MAIN="src/main.tsx"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-shared-runtime.test.tsx"

rm -rf "$OUT"
mkdir -p "$OUT" "$BACKUP"

echo
echo "[1/9] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/pre-tsc.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/pre-tsc.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

PROVIDER_DIRECT_BEFORE=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$PROVIDER" \
    2>/dev/null || true
)

PROVIDER_OWNER_BEFORE=$(
  grep -c -E \
    'workspaceRuntimeOwner' \
    "$PROVIDER" \
    2>/dev/null || true
)

echo "TypeScript errors      : $PRE_TSC_ERRORS"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Provider direct runtime: $PROVIDER_DIRECT_BEFORE"
echo "Provider owner refs    : $PROVIDER_OWNER_BEFORE"

if \
  [ "$PRE_TSC_ERRORS" -ne 0 ] || \
  [ "$HTTP_STATUS" != "200" ] || \
  [ "$PROVIDER_DIRECT_BEFORE" -ne 1 ] || \
  [ "$PROVIDER_OWNER_BEFORE" -ne 0 ]
then
  echo
  echo "⚠ BASELINE CONTRACT INVALID"
  exit 1
fi

echo
echo "[2/9] BACKUP"

cp "$PROVIDER" \
  "$BACKUP/WorkspaceProvider.tsx"

echo "✓ backup $PROVIDER"

echo
echo "[3/9] MIGRATE PROVIDER TO SHARED OWNER"

cat > "$PROVIDER" <<'EOF'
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
  WorkspaceId,
  WorkspaceProviderProps,
} from "../../contracts"

import {
  workspaceRuntimeOwner,
} from "../../runtime"

export function WorkspaceProvider({
  children,
  workspaces = defaultWorkspaces,
  initialWorkspaceId,
}: WorkspaceProviderProps) {
  const runtime =
    useMemo(
      () =>
        workspaceRuntimeOwner.getRuntime(
          workspaces,
        ),
      [workspaces],
    )

  const service =
    runtime.service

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
        workspaceId: WorkspaceId,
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

echo "✓ WorkspaceProvider migrated to shared runtime owner"

echo
echo "[4/9] OWNERSHIP CONTRACT AUDIT"

PROVIDER_OWNER_REFS=$(
  grep -c \
    'workspaceRuntimeOwner' \
    "$PROVIDER" || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" || true
)

PROVIDER_DIRECT_RUNTIME=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$PROVIDER" || true
)

PROVIDER_REGISTRY_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRegistry[[:space:]]*\(' \
    "$PROVIDER" || true
)

PROVIDER_SERVICE_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceService[[:space:]]*\(' \
    "$PROVIDER" || true
)

OWNER_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$OWNER" || true
)

OWNER_INSTANCE_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntimeOwner[[:space:]]*\(' \
    "$OWNER" || true
)

echo "Provider owner refs       : $PROVIDER_OWNER_REFS"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime   : $PROVIDER_DIRECT_RUNTIME"
echo "Provider registry creation: $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation : $PROVIDER_SERVICE_CREATION"
echo "Owner runtime creation    : $OWNER_RUNTIME_CREATION"
echo "Owner singleton creation  : $OWNER_INSTANCE_CREATION"

if \
  [ "$PROVIDER_GET_RUNTIME" -ne 1 ] || \
  [ "$PROVIDER_DIRECT_RUNTIME" -ne 0 ] || \
  [ "$PROVIDER_REGISTRY_CREATION" -ne 0 ] || \
  [ "$PROVIDER_SERVICE_CREATION" -ne 0 ] || \
  [ "$OWNER_RUNTIME_CREATION" -ne 1 ] || \
  [ "$OWNER_INSTANCE_CREATION" -ne 1 ]
then
  echo
  echo "⚠ OWNERSHIP CONTRACT INVALID"
  exit 1
fi

echo "✓ provider ownership migrated"

echo
echo "[5/9] CREATE SHARED RUNTIME TEST HARNESS"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'EOF'
// @vitest-environment jsdom

import {
  StrictMode,
} from "react"

import {
  cleanup,
  fireEvent,
  render,
  screen,
} from "@testing-library/react"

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
  useWorkspace,
} from "../hooks"

import {
  WorkspaceProvider,
} from "../providers"

import {
  workspaceRuntimeOwner,
} from "../runtime"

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
]

function Probe() {
  const {
    workspaces: availableWorkspaces,
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <span data-testid="count">
        {availableWorkspaces.length}
      </span>

      <span data-testid="active">
        {activeWorkspace?.id ?? "none"}
      </span>

      <button
        type="button"
        onClick={() =>
          selectWorkspace("beta")
        }
      >
        select-beta
      </button>
    </div>
  )
}

beforeEach(() => {
  workspaceRuntimeOwner.reset()
})

afterEach(() => {
  cleanup()
  workspaceRuntimeOwner.reset()
})

describe(
  "WorkspaceProvider shared runtime migration",
  () => {
    it(
      "creates runtime through shared owner",
      () => {
        expect(
          workspaceRuntimeOwner.peek(),
        ).toBeNull()

        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).not.toBeNull()

        expect(
          screen
            .getByTestId("count")
            .textContent,
        ).toBe("2")
      },
    )

    it(
      "provider uses owner runtime service",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        const runtime =
          workspaceRuntimeOwner.peek()

        expect(runtime).not.toBeNull()

        runtime?.service.select("alpha")

        expect(
          runtime?.service
            .getActive()?.id,
        ).toBe("alpha")
      },
    )

    it(
      "supports initial workspace",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId="alpha"
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen
            .getByTestId("active")
            .textContent,
        ).toBe("alpha")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("alpha")
      },
    )

    it(
      "selection updates shared runtime",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        fireEvent.click(
          screen.getByRole(
            "button",
            {
              name: "select-beta",
            },
          ),
        )

        expect(
          screen
            .getByTestId("active")
            .textContent,
        ).toBe("beta")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("beta")
      },
    )

    it(
      "reuses the same runtime",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        const first =
          workspaceRuntimeOwner.peek()

        const second =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        expect(second).toBe(first)
      },
    )

    it(
      "survives React StrictMode",
      () => {
        render(
          <StrictMode>
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="alpha"
            >
              <Probe />
            </WorkspaceProvider>
          </StrictMode>,
        )

        expect(
          screen
            .getByTestId("active")
            .textContent,
        ).toBe("alpha")

        expect(
          workspaceRuntimeOwner.peek(),
        ).not.toBeNull()
      },
    )
  },
)
EOF

echo "✓ temporary shared runtime tests created"

echo
echo "[6/9] EXECUTE MIGRATION TESTS"

LIST_EXIT=0

npx vitest list "$TEST_FILE" \
  > "$OUT/test-list.log" 2>&1 ||
  LIST_EXIT=$?

cat "$OUT/test-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-provider-shared-runtime.test.tsx >' \
    "$OUT/test-list.log" || true
)

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$OUT/test.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/test.log"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"
echo "Vitest exit      : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary shared runtime tests removed"

echo
echo "[7/9] TYPESCRIPT + BUILD GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

BUILD_EXIT=0

npm run build \
  > "$OUT/build.log" 2>&1 ||
  BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] ISOLATION + RUNTIME GATES"

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

ENGINE_OWNER_REFS=$(
  grep -c -E \
    'WorkspaceRuntimeOwner|workspaceRuntimeOwner' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime[[:space:]]*\(' \
    "$ENGINE" \
    2>/dev/null || true
)

ENGINE_DOMAIN_IMPORTS=$(
  grep -c -E \
    'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE" \
    2>/dev/null || true
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    "$MAIN" \
    2>/dev/null || true
)

echo "Dev HTTP status        : $HTTP_STATUS"
echo "Engine owner refs      : $ENGINE_OWNER_REFS"
echo "Engine runtime creation: $ENGINE_RUNTIME_CREATION"
echo "Engine domain imports  : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs: $MAIN_WORKSPACE_REFS"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.58 RESULT"
echo "========================================"

echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $TESTS_DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TSC_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $HTTP_STATUS"
echo
echo "Provider owner refs      : $PROVIDER_OWNER_REFS"
echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Provider direct runtime  : $PROVIDER_DIRECT_RUNTIME"
echo "Provider registry create : $PROVIDER_REGISTRY_CREATION"
echo "Provider service create  : $PROVIDER_SERVICE_CREATION"
echo "Owner runtime creation   : $OWNER_RUNTIME_CREATION"
echo "Owner singleton creation : $OWNER_INSTANCE_CREATION"
echo "Engine owner refs        : $ENGINE_OWNER_REFS"
echo "Engine runtime creation  : $ENGINE_RUNTIME_CREATION"
echo "Engine domain imports    : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs  : $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$TESTS_DISCOVERED" -eq 6 ] &&
  echo "✓ 6 MIGRATION TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 6 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ SHARED RUNTIME TESTS PASS" ||
  echo "⚠ SHARED RUNTIME TESTS FAILED"

[ "$PROVIDER_GET_RUNTIME" -eq 1 ] &&
  [ "$PROVIDER_DIRECT_RUNTIME" -eq 0 ] &&
  echo "✓ PROVIDER USES SHARED OWNER" ||
  echo "⚠ PROVIDER OWNERSHIP INVALID"

[ "$PROVIDER_REGISTRY_CREATION" -eq 0 ] &&
  [ "$PROVIDER_SERVICE_CREATION" -eq 0 ] &&
  echo "✓ PROVIDER HAS NO DOMAIN CONSTRUCTION" ||
  echo "⚠ PROVIDER DIRECT DOMAIN CONSTRUCTION"

[ "$OWNER_RUNTIME_CREATION" -eq 1 ] &&
  [ "$OWNER_INSTANCE_CREATION" -eq 1 ] &&
  echo "✓ SHARED OWNER CONTRACT INTACT" ||
  echo "⚠ SHARED OWNER CONTRACT INVALID"

[ "$ENGINE_OWNER_REFS" -eq 0 ] &&
  [ "$ENGINE_RUNTIME_CREATION" -eq 0 ] &&
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT WORKSPACE INTEGRATION DETECTED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$TESTS_DISCOVERED" -eq 6 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$PROVIDER_GET_RUNTIME" -eq 1 ] && \
  [ "$PROVIDER_DIRECT_RUNTIME" -eq 0 ] && \
  [ "$PROVIDER_REGISTRY_CREATION" -eq 0 ] && \
  [ "$PROVIDER_SERVICE_CREATION" -eq 0 ] && \
  [ "$OWNER_RUNTIME_CREATION" -eq 1 ] && \
  [ "$OWNER_INSTANCE_CREATION" -eq 1 ] && \
  [ "$ENGINE_OWNER_REFS" -eq 0 ] && \
  [ "$ENGINE_RUNTIME_CREATION" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$MAIN_WORKSPACE_REFS" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.58 SUCCESS"
  echo
  echo "WORKSPACE RUNTIME  : CANONICAL"
  echo "SHARED OWNER       : ACTIVE"
  echo "PROVIDER OWNERSHIP : MIGRATED"
  echo "WORKSPACE ENGINE   : ISOLATED"
  echo "ENGINE INTEGRATION : NOT STARTED"
  echo "ROOT INTEGRATION   : NOT STARTED"
  echo "========================================"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.58 GATE FAILED"
  echo "========================================"
  exit 1
fi

echo
echo "MODIFIED:"
echo "  $PROVIDER"

echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceRuntimeOwner"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  legacy workspace scaffolds"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.59 — WORKSPACE ENGINE SHARED RUNTIME INTEGRATION READINESS"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.58 SELESAI"
echo "========================================"
