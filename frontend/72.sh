#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.72 — WORKSPACE CONFIGURATION ORDER SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00072"
BACKUP_DIR=".patch-backups/PATCH000.72"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-order-semantics.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"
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
  grep -c "error TS" "$LOG_DIR/tsc-pre.log" \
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
echo "[3/9] INSTALL ORDER-INSENSITIVE IDENTITY"

cat > "$OWNER" <<'TS'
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

  const rightById =
    new Map(
      right.map(
        workspace => [
          workspace.id,
          workspace,
        ] as const,
      ),
    )

  if (rightById.size !== right.length) {
    return false
  }

  const leftIds =
    new Set(
      left.map(
        workspace => workspace.id,
      ),
    )

  if (leftIds.size !== left.length) {
    return false
  }

  return left.every(
    workspace => {
      const candidate =
        rightById.get(
          workspace.id,
        )

      return (
        candidate !== undefined &&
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
TS

echo "✓ order-insensitive configuration identity installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

cat "$OWNER"

POSITION_INDEX_REFS=$(
  grep -c 'right\[index\]' "$OWNER" \
    2>/dev/null || true
)

MAP_REFS=$(
  grep -c 'rightById' "$OWNER" \
    2>/dev/null || true
)

LEFT_ID_SET_REFS=$(
  grep -c 'leftIds' "$OWNER" \
    2>/dev/null || true
)

CONFLICT_GUARD_REFS=$(
  grep -c \
    'Workspace runtime configuration conflict' \
    "$OWNER" \
    2>/dev/null || true
)

echo
echo "Position index refs : $POSITION_INDEX_REFS"
echo "ID map refs         : $MAP_REFS"
echo "Left ID set refs    : $LEFT_ID_SET_REFS"
echo "Conflict guard refs : $CONFLICT_GUARD_REFS"

echo
echo "[5/9] CREATE SEMANTICS HARNESS"

cat > "$TEST_FILE" <<'TS'
// @vitest-environment node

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
  WorkspaceRuntimeOwner,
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

describe(
  "Workspace configuration order semantics",
  () => {
    let owner:
      WorkspaceRuntimeOwner | null = null

    const createOwner = () => {
      owner =
        new WorkspaceRuntimeOwner()

      return owner
    }

    afterEach(() => {
      owner?.reset()
      owner = null
    })

    it(
      "reuses runtime for equivalent configuration in the same order",
      () => {
        const currentOwner =
          createOwner()

        const first =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        const second =
          currentOwner.getRuntime([
            { ...workspaceA },
            { ...workspaceB },
            { ...workspaceC },
          ])

        expect(second).toBe(first)
      },
    )

    it(
      "reuses runtime for equivalent configuration in reverse order",
      () => {
        const currentOwner =
          createOwner()

        const first =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        const second =
          currentOwner.getRuntime([
            { ...workspaceC },
            { ...workspaceB },
            { ...workspaceA },
          ])

        expect(second).toBe(first)
      },
    )

    it(
      "reuses runtime for equivalent configuration in rotated order",
      () => {
        const currentOwner =
          createOwner()

        const first =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        const second =
          currentOwner.getRuntime([
            { ...workspaceB },
            { ...workspaceC },
            { ...workspaceA },
          ])

        expect(second).toBe(first)
      },
    )

    it(
      "rejects a configuration with a missing workspace",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "rejects renamed workspace regardless of order",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceC,
            {
              ...workspaceA,
              name: "Workspace A Renamed",
            },
            workspaceB,
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "rejects changed enabled state regardless of order",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        expect(() =>
          currentOwner.getRuntime([
            {
              ...workspaceB,
              enabled: false,
            },
            workspaceC,
            workspaceA,
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "rejects duplicate workspace ids in later configuration",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceA,
            {
              ...workspaceA,
            },
          ]),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "rejects duplicate workspace ids in first configuration",
      () => {
        const currentOwner =
          createOwner()

        expect(() =>
          currentOwner.getRuntime([
            workspaceA,
            {
              ...workspaceA,
            },
          ]),
        ).toThrow(
          "Workspace already registered: a",
        )

        expect(
          currentOwner.peek(),
        ).toBeNull()
      },
    )

    it(
      "preserves canonical runtime after rejected conflict",
      () => {
        const currentOwner =
          createOwner()

        const canonical =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        expect(() =>
          currentOwner.getRuntime([
            workspaceC,
            {
              ...workspaceB,
              name: "Conflict",
            },
            workspaceA,
          ]),
        ).toThrow()

        const resolved =
          currentOwner.getRuntime([
            workspaceC,
            workspaceA,
            workspaceB,
          ])

        expect(resolved).toBe(canonical)
        expect(
          currentOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "reset allows reordered configuration to establish a new runtime",
      () => {
        const currentOwner =
          createOwner()

        const first =
          currentOwner.getRuntime([
            workspaceA,
            workspaceB,
            workspaceC,
          ])

        currentOwner.reset()

        const second =
          currentOwner.getRuntime([
            workspaceC,
            workspaceB,
            workspaceA,
          ])

        expect(second).not.toBe(first)

        expect(
          second.service.list().map(
            workspace => workspace.id,
          ),
        ).toEqual([
          "c",
          "b",
          "a",
        ])
      },
    )
  },
)
TS

echo "✓ order semantics harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1
LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-configuration-order-semantics.test.ts' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1
VITEST_EXIT=$?

cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"
echo "✓ temporary semantics harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c "error TS" "$LOG_DIR/tsc.log" \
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

ENGINE_RESET_REFS=$(
  grep -c 'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E -c \
    'new (WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$ROOT" \
    2>/dev/null || true
)

PROVIDER_DIRECT_RUNTIME=$(
  grep -E -c \
    'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    "$PROVIDER" \
    2>/dev/null || true
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Provider direct runtime  : $PROVIDER_DIRECT_RUNTIME"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.72 RESULT"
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
echo "ID map refs               : $MAP_REFS"
echo "Left ID set refs          : $LEFT_ID_SET_REFS"
echo "Conflict guard refs       : $CONFLICT_GUARD_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Provider direct runtime   : $PROVIDER_DIRECT_RUNTIME"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

FAILED=0

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 10 ]; then
  echo "✓ 10 ORDER SEMANTICS TESTS DISCOVERED"
else
  echo "⚠ ORDER TEST DISCOVERY FAILED"
  FAILED=1
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ ORDER-INSENSITIVE SEMANTICS PASS"
else
  echo "⚠ ORDER SEMANTICS TESTS FAILED"
  FAILED=1
fi

if [ "$POSITION_INDEX_REFS" -eq 0 ]; then
  echo "✓ POSITION-BASED COMPARISON REMOVED"
else
  echo "⚠ POSITION-BASED COMPARISON REMAINS"
  FAILED=1
fi

if [ "$MAP_REFS" -gt 0 ]; then
  echo "✓ WORKSPACE ID LOOKUP ACTIVE"
else
  echo "⚠ WORKSPACE ID LOOKUP MISSING"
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

if [ "$PROVIDER_DIRECT_RUNTIME" -eq 0 ]; then
  echo "✓ PROVIDER SHARED OWNERSHIP PRESERVED"
else
  echo "⚠ PROVIDER DIRECT RUNTIME DETECTED"
  FAILED=1
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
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
echo "NEW ORDER SEMANTICS:"
echo
echo "  [A, B, C]"
echo "      ↓"
echo "  establishes canonical runtime"
echo
echo "  [C, B, A]"
echo "      ↓"
echo "  same workspace identities"
echo "      ↓"
echo "  canonical runtime reused"
echo
echo "  [B, C, A]"
echo "      ↓"
echo "  canonical runtime reused"
echo
echo "IDENTITY STILL INCLUDES:"
echo "  workspace.id"
echo "  workspace.name"
echo "  workspace.enabled"
echo
echo "CONFLICT STILL INCLUDES:"
echo "  missing workspace"
echo "  additional workspace"
echo "  changed name"
echo "  changed enabled state"
echo "  duplicate workspace id"
echo
echo "ORDER:"
echo "  NOT part of configuration identity"

echo
if [ "$FAILED" -eq 0 ]; then
  echo "========================================"
  echo "✓ PATCH000.72 SUCCESS"
  echo
  echo "CONFIG IDENTITY : ORDER-INSENSITIVE"
  echo "SAME SET        : REUSED"
  echo "REORDERED SET   : REUSED"
  echo "CONFLICTING SET : REJECTED"
  echo "RUNTIME PATH    : SINGLE"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.72 FAILED"
  echo
  echo "RESTORE IF REQUIRED:"
  echo "cp $BACKUP_DIR/WorkspaceRuntimeOwner.ts $OWNER"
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
echo "PATCH000.73 — WORKSPACE CONFIGURATION ORDER LIFECYCLE VERIFICATION"

echo
echo "========================================"
echo " PATCH000.72 SELESAI"
echo "========================================"

exit "$FAILED"
