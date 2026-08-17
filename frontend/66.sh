#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.66 — WORKSPACE ACTIVE SELECTION SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00066"
BACKUP_DIR=".patch-backups/PATCH000.66"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-active-selection-semantics.test.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit --pretty false \
  >"$LOG_DIR/ts-before.log" 2>&1

TS_BEFORE=$(
  grep -c "error TS" \
    "$LOG_DIR/ts-before.log" || true
)

DEV_HTTP_BEFORE=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard || true
)

echo "TypeScript errors : $TS_BEFORE"
echo "Dev HTTP status   : $DEV_HTTP_BEFORE"

echo
echo "[2/9] BACKUP"

cp "$PROVIDER" \
  "$BACKUP_DIR/WorkspaceProvider.tsx"

echo "✓ WorkspaceProvider backed up"

echo
echo "[3/9] INSTALL ACTIVE SELECTION PRECEDENCE"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/shared/workspace/providers/"
    "WorkspaceProvider/WorkspaceProvider.tsx"
)

text = path.read_text()

old = '''  ] = useState<Workspace | null>(
    () => {
      if (!initialWorkspaceId) {
        return null
      }

      return service.select(
        initialWorkspaceId,
      )
    },
  )
'''

new = '''  ] = useState<Workspace | null>(
    () => {
      if (initialWorkspaceId) {
        return service.select(
          initialWorkspaceId,
        )
      }

      return service.getActive()
    },
  )
'''

if old not in text:
    raise SystemExit(
        "Expected provider initializer not found"
    )

path.write_text(
    text.replace(old, new, 1)
)
PY

echo "✓ active selection precedence installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

sed -n '1,220p' "$PROVIDER"

GET_ACTIVE_REFS=$(
  grep -c "service.getActive()" \
    "$PROVIDER" || true
)

INITIAL_SELECT_REFS=$(
  grep -c "service.select" \
    "$PROVIDER" || true
)

DIRECT_RUNTIME=$(
  grep -c -E \
    'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    "$PROVIDER" || true
)

REGISTRY_CREATE=$(
  grep -c -E \
    'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    "$PROVIDER" || true
)

SERVICE_CREATE=$(
  grep -c -E \
    'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    "$PROVIDER" || true
)

echo
echo "Provider getActive refs   : $GET_ACTIVE_REFS"
echo "Provider select refs      : $INITIAL_SELECT_REFS"
echo "Provider direct runtime   : $DIRECT_RUNTIME"
echo "Provider registry create  : $REGISTRY_CREATE"
echo "Provider service create   : $SERVICE_CREATE"

echo
echo "[5/9] CREATE SEMANTICS HARNESS"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'TEST'
/* @vitest-environment jsdom */

import {
  StrictMode,
} from "react"

import {
  act,
  cleanup,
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

import {
  WorkspaceProvider,
} from "../providers"

import {
  workspaceRuntimeOwner,
} from "../runtime"

import {
  useWorkspace,
} from "../hooks"

import type {
  Workspace,
} from "../contracts"

const workspaces:
  readonly Workspace[] = [
    {
      id: "default",
      name: "Default Workspace",
      enabled: true,
    },
    {
      id: "secondary",
      name: "Secondary Workspace",
      enabled: true,
    },
    {
      id: "third",
      name: "Third Workspace",
      enabled: true,
    },
    {
      id: "disabled",
      name: "Disabled Workspace",
      enabled: false,
    },
  ]

function Probe() {
  const {
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (
    <div>
      <div data-testid="active">
        {activeWorkspace?.id ?? "null"}
      </div>

      <button
        type="button"
        onClick={() =>
          selectWorkspace("secondary")
        }
      >
        select-secondary
      </button>
    </div>
  )
}

describe(
  "Workspace active selection semantics",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    afterEach(() => {
      cleanup()
      workspaceRuntimeOwner.reset()
    })

    it(
      "keeps active workspace null when no selection exists",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("null")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive(),
        ).toBeNull()
      },
    )

    it(
      "uses explicit initialWorkspaceId",
      () => {
        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId="default"
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("default")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("default")
      },
    )

    it(
      "hydrates provider from existing runtime selection",
      () => {
        const runtime =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        runtime.service.select(
          "secondary",
        )

        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("secondary")

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("secondary")
      },
    )

    it(
      "preserves runtime selection across provider remount",
      () => {
        const first =
          render(
            <WorkspaceProvider
              workspaces={workspaces}
            >
              <Probe />
            </WorkspaceProvider>,
          )

        act(() => {
          screen
            .getByRole(
              "button",
              {
                name:
                  "select-secondary",
              },
            )
            .click()
        })

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("secondary")

        first.unmount()

        render(
          <WorkspaceProvider
            workspaces={workspaces}
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("secondary")

        expect(
          workspaceRuntimeOwner
            .peek()
            ?.service
            .getActive()
            ?.id,
        ).toBe("secondary")
      },
    )

    it(
      "explicit initialWorkspaceId overrides existing runtime selection",
      () => {
        const runtime =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        runtime.service.select(
          "secondary",
        )

        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId="third"
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("third")

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("third")
      },
    )

    it(
      "rejects unknown explicit initial workspace",
      () => {
        expect(() =>
          render(
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId="unknown"
            >
              <Probe />
            </WorkspaceProvider>,
          ),
        ).toThrow(
          "Workspace not found: unknown",
        )
      },
    )

    it(
      "rejects disabled explicit initial workspace",
      () => {
        expect(() =>
          render(
            <WorkspaceProvider
              workspaces={workspaces}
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
      "preserves semantics under React StrictMode",
      () => {
        const runtime =
          workspaceRuntimeOwner.getRuntime(
            workspaces,
          )

        runtime.service.select(
          "secondary",
        )

        render(
          <StrictMode>
            <WorkspaceProvider
              workspaces={workspaces}
            >
              <Probe />
            </WorkspaceProvider>
          </StrictMode>,
        )

        expect(
          screen.getByTestId("active")
            .textContent,
        ).toBe("secondary")

        expect(
          runtime.service
            .getActive()
            ?.id,
        ).toBe("secondary")
      },
    )
  },
)
TEST

echo "✓ semantics harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list \
  "$TEST_FILE" \
  >"$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TESTS_DISCOVERED=$(
  grep -c \
    "Workspace active selection semantics >" \
    "$LOG_DIR/list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"
echo

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/test.log"

TEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary semantics harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  --pretty false \
  >"$LOG_DIR/ts-after.log" 2>&1

TS_AFTER=$(
  grep -c "error TS" \
    "$LOG_DIR/ts-after.log" || true
)

npm run build \
  >"$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_AFTER"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP_FINAL=$(
  curl -s -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173/dashboard || true
)

RUNTIME_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l
)

REGISTRY_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l
)

SERVICE_CREATIONS=$(
  grep -R -E \
    'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  wc -l
)

ENGINE_RESET=$(
  grep -c \
    "workspaceRuntimeOwner.reset" \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    || true
)

ROOT_CONSTRUCTION=$(
  grep -c -E \
    'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    src/main.tsx || true
)

echo "Dev HTTP status          : $DEV_HTTP_FINAL"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET"
echo "Root domain construction : $ROOT_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.66 RESULT"
echo "========================================"
echo "Pre TypeScript errors    : $TS_BEFORE"
echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $TESTS_DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TS_AFTER"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $DEV_HTTP_FINAL"
echo
echo "Provider getActive refs  : $GET_ACTIVE_REFS"
echo "Provider select refs     : $INITIAL_SELECT_REFS"
echo "Provider direct runtime  : $DIRECT_RUNTIME"
echo "Provider registry create : $REGISTRY_CREATE"
echo "Provider service create  : $SERVICE_CREATE"
echo
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET"
echo "Root domain construction : $ROOT_CONSTRUCTION"
echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$TESTS_DISCOVERED" -eq 8 ]; then
  echo "✓ 8 SEMANTICS TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 8 SEMANTICS TESTS"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ ACTIVE SELECTION SEMANTICS PASS"
else
  echo "⚠ ACTIVE SELECTION SEMANTICS FAILED"
fi

if [ "$TS_AFTER" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT DIRTY"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP_FINAL" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP_FINAL"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE DOMAIN CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION CONTRACT CHANGED"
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
echo "ACTIVE SELECTION PRECEDENCE:"
echo
echo "  1. explicit initialWorkspaceId"
echo "  2. existing shared runtime selection"
echo "  3. null"
echo
echo "DEFAULT WORKSPACE:"
echo "  available configuration only"
echo "  NOT automatically selected"
echo
echo "EXPECTED RESULT:"
echo "  provider remount hydrates existing"
echo "  WorkspaceService active selection"
echo
echo "MODIFIED:"
echo "  $PROVIDER"
echo
echo "NOT MODIFIED:"
echo "  WorkspaceService"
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
echo "Backup:"
echo "$BACKUP_DIR"
echo
echo "Logs:"
echo "$LOG_DIR"
echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.67 — WORKSPACE ACTIVE SELECTION LIFECYCLE VERIFICATION"
echo "========================================"
echo " PATCH000.66 SELESAI"
echo "========================================"
