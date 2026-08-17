#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.55 — WORKSPACE PROVIDER RUNTIME MIGRATION"
echo "========================================"

OUT="/tmp/patch00055"
BACKUP=".patch-backups/PATCH000.55"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-runtime-migration.test.tsx"

rm -rf "$OUT"
mkdir -p "$OUT" "$BACKUP"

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
echo "[2/8] BACKUP"

mkdir -p "$BACKUP/$(dirname "$PROVIDER")"
cp "$PROVIDER" "$BACKUP/$PROVIDER"

echo "✓ backup $PROVIDER"


echo
echo "[3/8] MIGRATE PROVIDER TO WORKSPACE RUNTIME"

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
  WorkspaceRuntime,
} from "../../runtime"

export function WorkspaceProvider({
  children,
  workspaces = defaultWorkspaces,
  initialWorkspaceId,
}: WorkspaceProviderProps) {
  const runtime =
    useMemo(
      () =>
        new WorkspaceRuntime(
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

echo "✓ WorkspaceProvider migrated"

echo
echo "===== resulting WorkspaceProvider ====="
cat "$PROVIDER"


echo
echo "[4/8] OWNERSHIP CONTRACT AUDIT"

PROVIDER_RUNTIME_IMPORTS=$(
  grep -c \
    'WorkspaceRuntime' \
    "$PROVIDER" || true
)

PROVIDER_RUNTIME_CREATION=$(
  grep -c \
    'new WorkspaceRuntime' \
    "$PROVIDER" || true
)

PROVIDER_REGISTRY_CREATION=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$PROVIDER" || true
)

PROVIDER_SERVICE_CREATION=$(
  grep -c \
    'new WorkspaceService' \
    "$PROVIDER" || true
)

RUNTIME_REGISTRY_CREATION=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$RUNTIME" || true
)

RUNTIME_SERVICE_CREATION=$(
  grep -c \
    'new WorkspaceService' \
    "$RUNTIME" || true
)

echo "Provider runtime refs      : $PROVIDER_RUNTIME_IMPORTS"
echo "Provider runtime creation  : $PROVIDER_RUNTIME_CREATION"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"
echo "Runtime registry creation  : $RUNTIME_REGISTRY_CREATION"
echo "Runtime service creation   : $RUNTIME_SERVICE_CREATION"


echo
echo "[5/8] CREATE MIGRATION TEST HARNESS"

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

function Probe() {
  const {
    workspaces,
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <span data-testid="count">
        {workspaces.length}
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
        Select beta
      </button>
    </div>
  )
}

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

describe(
  "WorkspaceProvider runtime migration",
  () => {
    it(
      "provides workspaces through runtime",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen
            .getByTestId("count")
            .textContent,
        ).toBe("2")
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
      },
    )

    it(
      "switches active workspace",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId="alpha"
          >
            <Probe />
          </WorkspaceProvider>,
        )

        fireEvent.click(
          screen.getByRole(
            "button",
            {
              name: "Select beta",
            },
          ),
        )

        expect(
          screen
            .getByTestId("active")
            .textContent,
        ).toBe("beta")
      },
    )

    it(
      "rejects duplicate workspace ids",
      () => {
        const duplicates:
          readonly Workspace[] = [
            {
              id: "same",
              name: "First",
              enabled: true,
            },
            {
              id: "same",
              name: "Second",
              enabled: true,
            },
          ]

        expect(
          () =>
            render(
              <WorkspaceProvider
                workspaces={duplicates}
              >
                <Probe />
              </WorkspaceProvider>,
            ),
        ).toThrow(
          "Workspace already registered: same",
        )
      },
    )

    it(
      "rejects disabled initial workspace",
      () => {
        const disabled:
          readonly Workspace[] = [
            {
              id: "disabled",
              name: "Disabled",
              enabled: false,
            },
          ]

        expect(
          () =>
            render(
              <WorkspaceProvider
                workspaces={disabled}
                initialWorkspaceId="disabled"
              >
                <Probe />
              </WorkspaceProvider>,
            ),
        ).toThrow(
          "Workspace disabled: disabled",
        )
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
      },
    )
  },
)
EOF

echo "✓ migration harness created"


echo
echo "[6/8] EXECUTE MIGRATION TESTS"

LIST_EXIT=0

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1 ||
  LIST_EXIT=$?

cat "$OUT/list.log"

DISCOVERED=$(
  grep -c \
    'workspace-provider-runtime-migration.test.tsx >' \
    "$OUT/list.log" || true
)

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  > "$OUT/vitest.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/vitest.log"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"
echo "Vitest exit      : $TEST_EXIT"

rm -f "$TEST_FILE"
rmdir "$TEST_DIR" \
  2>/dev/null || true

echo "✓ temporary migration harness removed"


echo
echo "[7/8] ENGINEERING + ISOLATION GATES"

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

ENGINE_DOMAIN_IMPORTS=$(
  grep -c -E \
    'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE" \
    2>/dev/null || true
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    src/main.tsx \
    2>/dev/null || true
)

GLOBAL_REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    'new WorkspaceRegistry' \
    src/shared/workspace \
    2>/dev/null |
  wc -l
)

GLOBAL_SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    'new WorkspaceService' \
    src/shared/workspace \
    2>/dev/null |
  wc -l
)

echo "TypeScript errors          : $TSC_ERRORS"
echo "Build exit                 : $BUILD_EXIT"
echo "Dev HTTP status            : $HTTP_STATUS"
echo "Registry creations total   : $GLOBAL_REGISTRY_CREATIONS"
echo "Service creations total    : $GLOBAL_SERVICE_CREATIONS"
echo "Engine domain imports      : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.55 RESULT"
echo "========================================"

echo "Test discovery exit        : $LIST_EXIT"
echo "Tests discovered           : $DISCOVERED"
echo "Test execution exit        : $TEST_EXIT"
echo "TypeScript errors          : $TSC_ERRORS"
echo "Build exit                 : $BUILD_EXIT"
echo "Dev HTTP status            : $HTTP_STATUS"
echo
echo "Provider runtime refs      : $PROVIDER_RUNTIME_IMPORTS"
echo "Provider runtime creation  : $PROVIDER_RUNTIME_CREATION"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"
echo "Runtime registry creation  : $RUNTIME_REGISTRY_CREATION"
echo "Runtime service creation   : $RUNTIME_SERVICE_CREATION"
echo "Registry creations total   : $GLOBAL_REGISTRY_CREATIONS"
echo "Service creations total    : $GLOBAL_SERVICE_CREATIONS"
echo "Engine domain imports      : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$DISCOVERED" -eq 6 ] &&
  echo "✓ 6 MIGRATION TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 6 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ PROVIDER MIGRATION TESTS PASS" ||
  echo "⚠ PROVIDER MIGRATION TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$PROVIDER_RUNTIME_CREATION" -eq 1 ] &&
  echo "✓ PROVIDER USES WORKSPACE RUNTIME" ||
  echo "⚠ PROVIDER RUNTIME OWNERSHIP INVALID"

[ "$PROVIDER_REGISTRY_CREATION" -eq 0 ] &&
  [ "$PROVIDER_SERVICE_CREATION" -eq 0 ] &&
  echo "✓ PROVIDER DIRECT CONSTRUCTION REMOVED" ||
  echo "⚠ PROVIDER STILL CONSTRUCTS DOMAIN SERVICES"

[ "$GLOBAL_REGISTRY_CREATIONS" -eq 1 ] &&
  [ "$GLOBAL_SERVICE_CREATIONS" -eq 1 ] &&
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH" ||
  echo "⚠ DUPLICATE DOMAIN CONSTRUCTION DETECTED"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ ENGINE DOMAIN COUPLING DETECTED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT INTEGRATION DETECTED"


if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$DISCOVERED" -eq 6 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$PROVIDER_RUNTIME_CREATION" -eq 1 ] && \
  [ "$PROVIDER_REGISTRY_CREATION" -eq 0 ] && \
  [ "$PROVIDER_SERVICE_CREATION" -eq 0 ] && \
  [ "$GLOBAL_REGISTRY_CREATIONS" -eq 1 ] && \
  [ "$GLOBAL_SERVICE_CREATIONS" -eq 1 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$MAIN_WORKSPACE_REFS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.55 SUCCESS"
  echo
  echo "WORKSPACE RUNTIME  : CANONICAL"
  echo "PROVIDER OWNERSHIP : MIGRATED"
  echo "REGISTRY CREATION  : SINGLE PATH"
  echo "SERVICE CREATION   : SINGLE PATH"
  echo "ENGINE INTEGRATION : NOT STARTED"
  echo "ROOT INTEGRATION   : NOT STARTED"
  echo "========================================"
fi

echo
echo "MODIFIED:"
echo "  $PROVIDER"

echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  legacy workspace scaffolds"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.56 — WORKSPACE ENGINE RUNTIME OWNERSHIP READINESS"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.55 SELESAI"
echo "========================================"
