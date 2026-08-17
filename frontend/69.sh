#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.69 — WORKSPACE CONFIGURATION IDENTITY SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00069"
BACKUP_DIR=".patch-backups/PATCH000.69"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-identity-semantics.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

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
echo "[2/9] BACKUP"

cp "$OWNER" \
  "$BACKUP_DIR/WorkspaceRuntimeOwner.ts"

echo "✓ WorkspaceRuntimeOwner backed up"

echo
echo "[3/9] INSTALL CONFIGURATION IDENTITY SEMANTICS"

cat > "$OWNER" <<'EOF'
import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRuntime,
} from "./WorkspaceRuntime"

function configurationsEqual(
  left: readonly Workspace[],
  right: readonly Workspace[],
): boolean {
  if (left.length !== right.length) {
    return false
  }

  return left.every(
    (workspace, index) => {
      const candidate =
        right[index]

      return (
        candidate !== undefined &&
        workspace.id === candidate.id &&
        workspace.name === candidate.name &&
        workspace.enabled === candidate.enabled
      )
    },
  )
}

export class WorkspaceRuntimeOwner {
  private runtime:
    WorkspaceRuntime | null = null

  private configuration:
    readonly Workspace[] | null = null

  getRuntime(
    workspaces: readonly Workspace[],
  ): WorkspaceRuntime {
    if (this.runtime) {
      if (
        !this.configuration ||
        !configurationsEqual(
          this.configuration,
          workspaces,
        )
      ) {
        throw new Error(
          "Workspace runtime configuration conflict",
        )
      }

      return this.runtime
    }

    this.configuration =
      workspaces.map(
        workspace => ({
          ...workspace,
        }),
      )

    this.runtime =
      new WorkspaceRuntime(
        workspaces,
      )

    return this.runtime
  }

  peek():
    WorkspaceRuntime | null {
    return this.runtime
  }

  reset(): void {
    this.runtime = null
    this.configuration = null
  }
}

export const workspaceRuntimeOwner =
  new WorkspaceRuntimeOwner()
EOF

echo "✓ configuration identity semantics installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

cat "$OWNER"

CONFIG_EQUAL_REFS=$(
  grep -c \
    'configurationsEqual' \
    "$OWNER" \
    2>/dev/null || true
)

CONFIG_STATE_REFS=$(
  grep -c \
    'configuration' \
    "$OWNER" \
    2>/dev/null || true
)

CONFLICT_REFS=$(
  grep -c \
    'Workspace runtime configuration conflict' \
    "$OWNER" \
    2>/dev/null || true
)

RUNTIME_CREATION=$(
  grep -c \
    'new WorkspaceRuntime(' \
    "$OWNER" \
    2>/dev/null || true
)

echo
echo "Configuration equality refs : $CONFIG_EQUAL_REFS"
echo "Configuration state refs    : $CONFIG_STATE_REFS"
echo "Conflict guard refs          : $CONFLICT_REFS"
echo "Owner runtime creation       : $RUNTIME_CREATION"

echo
echo "[5/9] CREATE SEMANTICS HARNESS"

cat > "$TEST_FILE" <<'EOF'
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
  WorkspaceRuntimeOwner,
} from "../runtime"

const configurationA:
  readonly Workspace[] = [
    {
      id: "alpha",
      name: "Alpha",
      enabled: true,
    },
  ]

const equivalentConfigurationA:
  readonly Workspace[] = [
    {
      id: "alpha",
      name: "Alpha",
      enabled: true,
    },
  ]

const configurationB:
  readonly Workspace[] = [
    {
      id: "beta",
      name: "Beta",
      enabled: true,
    },
  ]

const renamedConfiguration:
  readonly Workspace[] = [
    {
      id: "alpha",
      name: "Alpha Renamed",
      enabled: true,
    },
  ]

const disabledConfiguration:
  readonly Workspace[] = [
    {
      id: "alpha",
      name: "Alpha",
      enabled: false,
    },
  ]

describe(
  "Workspace configuration identity semantics",
  () => {
    let owner:
      WorkspaceRuntimeOwner

    beforeEach(() => {
      owner =
        new WorkspaceRuntimeOwner()
    })

    afterEach(() => {
      owner.reset()
    })

    it(
      "creates runtime from first configuration",
      () => {
        const runtime =
          owner.getRuntime(
            configurationA,
          )

        expect(runtime).toBe(
          owner.peek(),
        )

        expect(
          runtime.service.get(
            "alpha",
          ),
        ).toBeDefined()
      },
    )

    it(
      "accepts the same configuration reference",
      () => {
        const first =
          owner.getRuntime(
            configurationA,
          )

        const second =
          owner.getRuntime(
            configurationA,
          )

        expect(second).toBe(first)
      },
    )

    it(
      "accepts structurally equivalent configuration",
      () => {
        const first =
          owner.getRuntime(
            configurationA,
          )

        const second =
          owner.getRuntime(
            equivalentConfigurationA,
          )

        expect(second).toBe(first)
      },
    )

    it(
      "rejects configuration with different workspace identity",
      () => {
        owner.getRuntime(
          configurationA,
        )

        expect(
          () =>
            owner.getRuntime(
              configurationB,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )
      },
    )

    it(
      "rejects renamed workspace configuration",
      () => {
        owner.getRuntime(
          configurationA,
        )

        expect(
          () =>
            owner.getRuntime(
              renamedConfiguration,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )
      },
    )

    it(
      "rejects changed enabled state",
      () => {
        owner.getRuntime(
          configurationA,
        )

        expect(
          () =>
            owner.getRuntime(
              disabledConfiguration,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )
      },
    )

    it(
      "preserves canonical runtime after rejected conflict",
      () => {
        const runtime =
          owner.getRuntime(
            configurationA,
          )

        expect(
          () =>
            owner.getRuntime(
              configurationB,
            ),
        ).toThrow()

        expect(
          owner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service.get(
            "alpha",
          ),
        ).toBeDefined()

        expect(
          runtime.service.get(
            "beta",
          ),
        ).toBeUndefined()
      },
    )

    it(
      "reset permits a new configuration identity",
      () => {
        const first =
          owner.getRuntime(
            configurationA,
          )

        owner.reset()

        const second =
          owner.getRuntime(
            configurationB,
          )

        expect(second).not.toBe(first)

        expect(
          second.service.get(
            "beta",
          ),
        ).toBeDefined()
      },
    )
  },
)
EOF

echo "✓ configuration semantics harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/test-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/test-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-configuration-identity-semantics.test.ts' \
    "$LOG_DIR/test-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"
echo

npx vitest run \
  "$TEST_FILE" \
  --environment node \
  --reporter verbose \
  > "$LOG_DIR/test.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/test.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary semantics harness removed"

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
echo "[8/9] OWNERSHIP + RUNTIME GATES"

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
echo " PATCH000.69 RESULT"
echo "========================================"

echo "Pre TypeScript errors    : $PRE_TS_ERRORS"
echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $TESTS_DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TS_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $DEV_HTTP"

echo
echo "Configuration equality   : $CONFIG_EQUAL_REFS"
echo "Configuration state refs : $CONFIG_STATE_REFS"
echo "Conflict guard refs      : $CONFLICT_REFS"

echo
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 8 ]; then
  echo "✓ 8 SEMANTICS TESTS DISCOVERED"
else
  echo "⚠ SEMANTICS TEST DISCOVERY FAILED"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ CONFIGURATION IDENTITY SEMANTICS PASS"
else
  echo "⚠ CONFIGURATION IDENTITY SEMANTICS FAILED"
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

echo
echo "CONFIGURATION IDENTITY SEMANTICS:"
echo
echo "  first configuration"
echo "        ↓"
echo "  establishes canonical identity"
echo
echo "  equivalent configuration"
echo "        ↓"
echo "  reuses canonical runtime"
echo
echo "  conflicting configuration"
echo "        ↓"
echo "  rejected"
echo "        ↓"
echo "  canonical runtime preserved"
echo
echo "  reset()"
echo "        ↓"
echo "  configuration identity released"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 8 ] &&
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
  echo "✓ PATCH000.69 SUCCESS"
  echo
  echo "CONFIG IDENTITY : GUARDED"
  echo "EQUIVALENT      : REUSED"
  echo "CONFLICTING     : REJECTED"
  echo "RUNTIME PATH    : SINGLE"
  echo "========================================"
else
  echo
  echo "========================================"
  echo "⚠ PATCH000.69 FAILED"
  echo
  echo "DO NOT CONTINUE TO NEXT PATCH."
  echo "DIAGNOSE THE FAILED CONTRACT FIRST."
  echo "========================================"
fi

echo
echo "MODIFIED:"
echo "  $OWNER"
echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceProvider"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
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
echo "PATCH000.70 — WORKSPACE CONFIGURATION IDENTITY LIFECYCLE VERIFICATION"

echo
echo "========================================"
echo " PATCH000.69 SELESAI"
echo "========================================"

exit 0
