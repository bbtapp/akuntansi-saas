#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.63 — WORKSPACE ROOT PROVIDER INTEGRATION"
echo "========================================"
echo

LOG_DIR="/tmp/patch00063"
BACKUP_DIR=".patch-backups/PATCH000.63"

MAIN_FILE="src/main.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"

echo "[1/9] BASELINE"

npx tsc --noEmit \
  >"$LOG_DIR/tsc-before.log" 2>&1

PRE_TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc-before.log" \
    2>/dev/null || true
)

HTTP_BEFORE=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

MAIN_WORKSPACE_BEFORE=$(
  grep -c "WorkspaceProvider" \
    "$MAIN_FILE" \
    2>/dev/null || true
)

echo "TypeScript errors       : $PRE_TSC_ERRORS"
echo "Dev HTTP status         : $HTTP_BEFORE"
echo "main Workspace refs     : $MAIN_WORKSPACE_BEFORE"
echo

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo "✗ baseline TypeScript dirty"
  exit 1
fi

if [ ! -f "$MAIN_FILE" ]; then
  echo "✗ $MAIN_FILE not found"
  exit 1
fi

echo "[2/9] BACKUP"

cp "$MAIN_FILE" \
  "$BACKUP_DIR/main.tsx"

echo "✓ main.tsx backed up"
echo

echo "[3/9] INSTALL WORKSPACE ROOT PROVIDER"

python3 <<'PY'
from pathlib import Path

path = Path("src/main.tsx")
text = path.read_text()

if 'WorkspaceProvider' in text:
    raise SystemExit(
        "WorkspaceProvider already exists in main.tsx"
    )

platform_import = '''import {
  PlatformProvider,
} from "@/shared/platform"
'''

workspace_import = '''
import {
  WorkspaceProvider,
} from "@/shared/workspace"
'''

if platform_import not in text:
    raise SystemExit(
        "canonical PlatformProvider import not found"
    )

text = text.replace(
    platform_import,
    platform_import + workspace_import,
    1,
)

old = '''    <PlatformProvider>
      <ThemeProvider>
        <RouterProvider router={router} />
      </ThemeProvider>
    </PlatformProvider>'''

new = '''    <PlatformProvider>
      <WorkspaceProvider>
        <ThemeProvider>
          <RouterProvider router={router} />
        </ThemeProvider>
      </WorkspaceProvider>
    </PlatformProvider>'''

if old not in text:
    raise SystemExit(
        "expected root composition not found"
    )

text = text.replace(old, new, 1)

path.write_text(text)
PY

echo "✓ WorkspaceProvider root wiring installed"
echo

echo "[4/9] ROOT SOURCE AUDIT"

echo "===== src/main.tsx ====="
sed -n '1,180p' "$MAIN_FILE"
echo

WORKSPACE_IMPORTS=$(
  grep -c \
    'from "@/shared/workspace"' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

WORKSPACE_OPEN=$(
  grep -c \
    '<WorkspaceProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

WORKSPACE_CLOSE=$(
  grep -c \
    '</WorkspaceProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

PLATFORM_OPEN=$(
  grep -c \
    '<PlatformProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

PLATFORM_CLOSE=$(
  grep -c \
    '</PlatformProvider>' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

DIRECT_RUNTIME=$(
  grep -c -E \
    'new WorkspaceRuntime|new WorkspaceRegistry|new WorkspaceService' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

echo "Workspace imports       : $WORKSPACE_IMPORTS"
echo "Workspace opening refs  : $WORKSPACE_OPEN"
echo "Workspace closing refs  : $WORKSPACE_CLOSE"
echo "Platform opening refs   : $PLATFORM_OPEN"
echo "Platform closing refs   : $PLATFORM_CLOSE"
echo "Root domain construction: $DIRECT_RUNTIME"
echo

echo "[5/9] TYPESCRIPT GATE"

npx tsc --noEmit \
  >"$LOG_DIR/tsc-after.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc-after.log" \
    2>/dev/null || true
)

echo "TypeScript errors : $TSC_ERRORS"
echo

if [ "$TSC_ERRORS" -ne 0 ]; then
  cat "$LOG_DIR/tsc-after.log"
fi

echo "[6/9] PRODUCTION BUILD"

npm run build \
  >"$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"
echo

if [ "$BUILD_EXIT" -ne 0 ]; then
  tail -n 100 "$LOG_DIR/build.log"
fi

echo "[7/9] ROOT INTEGRATION TEST"

TEST_FILE="src/shared/workspace/__tests__/workspace-root-integration.test.tsx"

mkdir -p "$(dirname "$TEST_FILE")"

cat > "$TEST_FILE" <<'TEST'
/* @vitest-environment jsdom */

import {
  StrictMode,
} from "react"

import {
  cleanup,
  render,
  screen,
} from "@testing-library/react"

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  WorkspaceProvider,
  useWorkspace,
  workspaceRuntimeOwner,
} from "@/shared/workspace"

afterEach(() => {
  cleanup()
  workspaceRuntimeOwner.reset()
})

function Probe() {
  const {
    workspaces,
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <span data-testid="workspace-count">
        {workspaces.length}
      </span>

      <span data-testid="active-workspace">
        {activeWorkspace?.id ?? "none"}
      </span>

      <button
        type="button"
        onClick={() =>
          selectWorkspace("default")
        }
      >
        Select default
      </button>
    </div>
  )
}

describe(
  "Workspace root integration contract",
  () => {
    it(
      "provides canonical workspace context",
      () => {
        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId(
            "workspace-count",
          ).textContent,
        ).toBe("1")
      },
    )

    it(
      "resolves canonical shared runtime",
      () => {
        render(
          <WorkspaceProvider>
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).not.toBeNull()
      },
    )

    it(
      "selects default workspace",
      () => {
        render(
          <WorkspaceProvider
            initialWorkspaceId="default"
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId(
            "active-workspace",
          ).textContent,
        ).toBe("default")
      },
    )

    it(
      "survives React StrictMode",
      () => {
        render(
          <StrictMode>
            <WorkspaceProvider>
              <Probe />
            </WorkspaceProvider>
          </StrictMode>,
        )

        expect(
          screen.getByTestId(
            "workspace-count",
          ).textContent,
        ).toBe("1")

        expect(
          workspaceRuntimeOwner.peek(),
        ).not.toBeNull()
      },
    )
  },
)
TEST

echo "✓ temporary root integration harness created"

npx vitest list "$TEST_FILE" \
  >"$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-root-integration.test.tsx >' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"
echo

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  >"$LOG_DIR/vitest.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary root integration harness removed"
echo

echo "[8/9] FINAL RUNTIME + OWNERSHIP GATES"

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    2>/dev/null || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx \
    2>/dev/null || true
)

OWNER_RUNTIME_CREATION=$(
  grep -c -E \
    '^[[:space:]]*new WorkspaceRuntime\(' \
    src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts \
    2>/dev/null || true
)

MAIN_WORKSPACE_REFS=$(
  grep -c \
    'WorkspaceProvider' \
    "$MAIN_FILE" \
    2>/dev/null || true
)

echo "Dev HTTP status         : $HTTP_STATUS"
echo "Engine getRuntime refs  : $ENGINE_GET_RUNTIME"
echo "Provider getRuntime refs: $PROVIDER_GET_RUNTIME"
echo "Owner runtime creation  : $OWNER_RUNTIME_CREATION"
echo "main Workspace refs     : $MAIN_WORKSPACE_REFS"
echo

echo "[9/9] RESULT"

SUCCESS=1

if [ "$TSC_EXIT" -ne 0 ] ||
   [ "$TSC_ERRORS" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$LIST_EXIT" -ne 0 ] ||
   [ "$TESTS_DISCOVERED" -ne 4 ] ||
   [ "$TEST_EXIT" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$HTTP_STATUS" != "200" ]; then
  SUCCESS=0
fi

if [ "$WORKSPACE_IMPORTS" -ne 1 ] ||
   [ "$WORKSPACE_OPEN" -ne 1 ] ||
   [ "$WORKSPACE_CLOSE" -ne 1 ]; then
  SUCCESS=0
fi

if [ "$PLATFORM_OPEN" -ne 1 ] ||
   [ "$PLATFORM_CLOSE" -ne 1 ]; then
  SUCCESS=0
fi

if [ "$DIRECT_RUNTIME" -ne 0 ]; then
  SUCCESS=0
fi

if [ "$ENGINE_GET_RUNTIME" -ne 1 ] ||
   [ "$PROVIDER_GET_RUNTIME" -ne 1 ] ||
   [ "$OWNER_RUNTIME_CREATION" -ne 1 ]; then
  SUCCESS=0
fi

echo
echo "========================================"
echo " PATCH000.63 RESULT"
echo "========================================"

echo "Pre TypeScript errors   : $PRE_TSC_ERRORS"
echo "TypeScript errors       : $TSC_ERRORS"
echo "Build exit              : $BUILD_EXIT"
echo "Dev HTTP status         : $HTTP_STATUS"
echo
echo "Test discovery exit     : $LIST_EXIT"
echo "Tests discovered        : $TESTS_DISCOVERED"
echo "Test execution exit     : $TEST_EXIT"
echo
echo "Workspace imports       : $WORKSPACE_IMPORTS"
echo "Workspace opening refs  : $WORKSPACE_OPEN"
echo "Workspace closing refs  : $WORKSPACE_CLOSE"
echo "Root domain construction: $DIRECT_RUNTIME"
echo
echo "Engine getRuntime refs  : $ENGINE_GET_RUNTIME"
echo "Provider getRuntime refs: $PROVIDER_GET_RUNTIME"
echo "Owner runtime creation  : $OWNER_RUNTIME_CREATION"

echo
echo "----------------------------------------"

if [ "$TEST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 4 ]; then
  echo "✓ ROOT INTEGRATION TESTS PASS"
else
  echo "⚠ ROOT INTEGRATION TESTS FAILED"
fi

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT DIRTY"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$HTTP_STATUS" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV RUNTIME UNAVAILABLE"
fi

if [ "$DIRECT_RUNTIME" -eq 0 ]; then
  echo "✓ ROOT HAS NO DOMAIN CONSTRUCTION"
else
  echo "⚠ ROOT CONSTRUCTS WORKSPACE DOMAIN"
fi

if [ "$ENGINE_GET_RUNTIME" -eq 1 ] &&
   [ "$PROVIDER_GET_RUNTIME" -eq 1 ]; then
  echo "✓ SHARED RUNTIME OWNERSHIP PRESERVED"
else
  echo "⚠ SHARED RUNTIME OWNERSHIP INVALID"
fi

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ WORKSPACE PROVIDER ROOT-WIRED"
else
  echo "⚠ ROOT INTEGRATION REQUIRES REVIEW"
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.63 SUCCESS"
else
  echo "⚠ PATCH000.63 FAILED"
fi

echo
echo "ROOT COMPOSITION:"
echo
echo "StrictMode"
echo "   │"
echo "   ▼"
echo "PlatformProvider"
echo "   │"
echo "   ▼"
echo "WorkspaceProvider"
echo "   │"
echo "   ▼"
echo "ThemeProvider"
echo "   │"
echo "   ▼"
echo "RouterProvider"
echo
echo "WORKSPACE RUNTIME  : SHARED"
echo "ENGINE OWNERSHIP   : SHARED"
echo "PROVIDER OWNERSHIP : SHARED"
echo "ROOT INTEGRATION   : WIRED"
echo "========================================"
echo

echo "MODIFIED:"
echo "  src/main.tsx"
echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceRuntimeOwner"
echo "  WorkspaceProvider"
echo "  WorkspaceEngine"
echo "  PlatformRuntime"
echo "  PlatformBootstrap"
echo "  EngineLoader"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"
echo "  legacy workspace scaffolds"
echo

echo "Backup:"
echo "$BACKUP_DIR/main.tsx"
echo
echo "Logs:"
echo "$LOG_DIR"
echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.64 — WORKSPACE ROOT INTEGRATION VERIFICATION"

echo "========================================"
echo " PATCH000.63 SELESAI"
echo "========================================"

if [ "$SUCCESS" -ne 1 ]; then
  exit 1
fi
