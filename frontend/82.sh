#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.82 — WORKSPACE REGISTRY OUTPUT ISOLATION SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00082"
BACKUP_DIR=".patch-backups/PATCH000.82"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-registry-output-isolation-semantics.test.ts"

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

npx tsc --noEmit \
  >"$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

PRE_TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/pre-tsc.log" || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://localhost:5173 \
    2>/dev/null || true
)

if [ -z "$DEV_HTTP" ]; then
  DEV_HTTP="000"
fi

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] BACKUP"

cp "$REGISTRY" \
  "$BACKUP_DIR/WorkspaceRegistry.ts"

echo "✓ WorkspaceRegistry backed up"

echo
echo "[3/9] INSTALL OUTPUT ISOLATION SEMANTICS"

cat > "$REGISTRY" <<'TS'
import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

function snapshotWorkspace(
  workspace: Workspace,
): Workspace {
  return {
    ...workspace,
  }
}

export class WorkspaceRegistry {
  private readonly workspaces =
    new Map<WorkspaceId, Workspace>()

  register(
    workspace: Workspace,
  ): void {
    if (this.workspaces.has(workspace.id)) {
      throw new Error(
        `Workspace already registered: ${workspace.id}`,
      )
    }

    const snapshot =
      snapshotWorkspace(workspace)

    this.workspaces.set(
      snapshot.id,
      snapshot,
    )
  }

  unregister(
    workspaceId: WorkspaceId,
  ): void {
    this.workspaces.delete(
      workspaceId,
    )
  }

  get(
    workspaceId: WorkspaceId,
  ): Workspace | undefined {
    const workspace =
      this.workspaces.get(
        workspaceId,
      )

    if (!workspace) {
      return undefined
    }

    return snapshotWorkspace(
      workspace,
    )
  }

  has(
    workspaceId: WorkspaceId,
  ): boolean {
    return this.workspaces.has(
      workspaceId,
    )
  }

  list(): readonly Workspace[] {
    return Array.from(
      this.workspaces.values(),
      workspace =>
        snapshotWorkspace(
          workspace,
        ),
    )
  }

  clear(): void {
    this.workspaces.clear()
  }
}
TS

echo "✓ registry output isolation installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

sed -n '1,320p' "$REGISTRY"

SNAPSHOT_FUNCTION_REFS=$(
  grep -c "function snapshotWorkspace" \
    "$REGISTRY" || true
)

SNAPSHOT_CALL_REFS=$(
  grep -c "snapshotWorkspace(" \
    "$REGISTRY" || true
)

DIRECT_GET_RETURN_REFS=$(
  grep -c "return this.workspaces.get" \
    "$REGISTRY" || true
)

echo
echo "Snapshot function refs  : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot call refs      : $SNAPSHOT_CALL_REFS"
echo "Direct get return refs  : $DIRECT_GET_RETURN_REFS"

echo
echo "[5/9] CREATE OUTPUT ISOLATION HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  describe,
  expect,
  it,
} from "vitest"

import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

import {
  WorkspaceRuntime,
} from "../runtime"

function createWorkspace(
  id: string,
  name: string,
  enabled = true,
): Workspace {
  return {
    id,
    name,
    enabled,
  }
}

describe(
  "Workspace registry output isolation semantics",
  () => {
    it(
      "registry get returns a snapshot instead of internal workspace identity",
      () => {
        const input =
          createWorkspace(
            "alpha",
            "Alpha",
          )

        const registry =
          new WorkspaceRegistry()

        registry.register(input)

        const first =
          registry.get("alpha")

        const second =
          registry.get("alpha")

        expect(first).toEqual(input)
        expect(second).toEqual(input)

        expect(first).not.toBe(input)
        expect(second).not.toBe(input)

        expect(first).not.toBe(second)
      },
    )

    it(
      "mutation through registry get does not alter later registry reads",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          createWorkspace(
            "alpha",
            "Alpha",
          ),
        )

        const workspace =
          registry.get("alpha")

        expect(workspace).toBeDefined()

        ;(
          workspace as {
            name: string
          }
        ).name =
          "Mutated"

        expect(
          registry.get("alpha")?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "registry list returns isolated workspace elements",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          createWorkspace(
            "alpha",
            "Alpha",
          ),
        )

        registry.register(
          createWorkspace(
            "beta",
            "Beta",
          ),
        )

        const first =
          registry.list()

        const second =
          registry.list()

        expect(first).toEqual(second)

        expect(first).not.toBe(second)

        expect(first[0]).not.toBe(
          second[0],
        )

        expect(first[1]).not.toBe(
          second[1],
        )
      },
    )

    it(
      "mutation through registry list does not alter later registry reads",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          createWorkspace(
            "alpha",
            "Alpha",
          ),
        )

        const listed =
          registry.list()

        ;(
          listed[0] as {
            name: string
          }
        ).name =
          "Mutated"

        expect(
          registry.get("alpha")?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "service get returns isolated workspace values",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
            ),
          ])

        const first =
          runtime.service.get(
            "alpha",
          )

        const second =
          runtime.service.get(
            "alpha",
          )

        expect(first).toEqual(second)

        expect(first).not.toBe(
          second,
        )
      },
    )

    it(
      "service list returns isolated workspace values",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
            ),
            createWorkspace(
              "beta",
              "Beta",
            ),
          ])

        const first =
          runtime.service.list()

        const second =
          runtime.service.list()

        expect(first).toEqual(second)

        expect(first[0]).not.toBe(
          second[0],
        )

        expect(first[1]).not.toBe(
          second[1],
        )
      },
    )

    it(
      "service select returns an isolated workspace value",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
            ),
          ])

        const selected =
          runtime.service.select(
            "alpha",
          )

        const current =
          runtime.service.get(
            "alpha",
          )

        expect(selected).toEqual(
          current,
        )

        expect(selected).not.toBe(
          current,
        )
      },
    )

    it(
      "service getActive preserves selection by ID while returning isolated values",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
            ),
          ])

        const selected =
          runtime.service.select(
            "alpha",
          )

        const firstActive =
          runtime.service.getActive()

        const secondActive =
          runtime.service.getActive()

        expect(firstActive).toEqual(
          selected,
        )

        expect(secondActive).toEqual(
          selected,
        )

        expect(firstActive).not.toBe(
          selected,
        )

        expect(secondActive).not.toBe(
          firstActive,
        )
      },
    )

    it(
      "mutation through service output cannot alter runtime workspace data",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
              true,
            ),
          ])

        const workspace =
          runtime.service.get(
            "alpha",
          )

        expect(workspace).toBeDefined()

        ;(
          workspace as {
            name: string
            enabled: boolean
          }
        ).name =
          "Mutated"

        ;(
          workspace as {
            name: string
            enabled: boolean
          }
        ).enabled =
          false

        expect(
          runtime.service.get(
            "alpha",
          ),
        ).toEqual({
          id: "alpha",
          name: "Alpha",
          enabled: true,
        })

        expect(
          runtime.service.select(
            "alpha",
          ),
        ).toEqual({
          id: "alpha",
          name: "Alpha",
          enabled: true,
        })
      },
    )

    it(
      "duplicate ID and registry membership semantics remain intact",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          createWorkspace(
            "alpha",
            "Alpha",
          ),
        )

        expect(
          registry.has("alpha"),
        ).toBe(true)

        expect(
          () =>
            registry.register(
              createWorkspace(
                "alpha",
                "Other Alpha",
              ),
            ),
        ).toThrow(
          "Workspace already registered: alpha",
        )

        registry.unregister(
          "alpha",
        )

        expect(
          registry.has("alpha"),
        ).toBe(false)

        expect(
          registry.get("alpha"),
        ).toBeUndefined()
      },
    )
  },
)
TS

echo "✓ output isolation harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list "$TEST_FILE" \
  >"$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    "workspace-registry-output-isolation-semantics.test.ts" \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"
echo

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  >"$LOG_DIR/vitest-run.log" 2>&1

TEST_EXIT=$?

cat "$LOG_DIR/vitest-run.log"

echo
echo "Vitest exit : $TEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary output isolation harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  >"$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" || true
)

npm run build \
  >"$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://localhost:5173 \
    2>/dev/null || true
)

if [ -z "$DEV_HTTP" ]; then
  DEV_HTTP="000"
fi

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceRuntime[[:space:]]*\\(" \
    src/shared src/main.tsx \
    2>/dev/null |
    grep -v "__tests__" |
    wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceRegistry[[:space:]]*\\(" \
    src/shared src/main.tsx \
    2>/dev/null |
    grep -v "__tests__" |
    wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceService[[:space:]]*\\(" \
    src/shared src/main.tsx \
    2>/dev/null |
    grep -v "__tests__" |
    wc -l
)

ENGINE_OWNER_RESET=$(
  grep -c \
    "workspaceRuntimeOwner.reset" \
    "$ENGINE" || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -E \
    "new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\\(" \
    "$ROOT" \
    2>/dev/null |
    wc -l
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"
echo
echo "========================================"
echo " PATCH000.82 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"
echo
echo "Snapshot function refs    : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot call refs        : $SNAPSHOT_CALL_REFS"
echo "Direct get return refs    : $DIRECT_GET_RETURN_REFS"
echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

FAILED=0

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
  FAILED=1
fi

if [ "$TESTS_DISCOVERED" -eq 10 ]; then
  echo "✓ 10 OUTPUT ISOLATION TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
  FAILED=1
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ OUTPUT ISOLATION SEMANTICS PASS"
else
  echo "⚠ OUTPUT ISOLATION TESTS FAILED"
  FAILED=1
fi

if [ "$SNAPSHOT_FUNCTION_REFS" -eq 1 ] &&
   [ "$DIRECT_GET_RETURN_REFS" -eq 0 ]; then
  echo "✓ REGISTRY OUTPUT SNAPSHOT VERIFIED"
else
  echo "⚠ REGISTRY OUTPUT SNAPSHOT AUDIT FAILED"
  FAILED=1
fi

if [ "$TS_ERRORS" -eq 0 ] &&
   [ "$TSC_EXIT" -eq 0 ]; then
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
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ DOMAIN CONSTRUCTION PATH CHANGED"
  FAILED=1
fi

if [ "$ENGINE_OWNER_RESET" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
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
  echo "✓ PATCH000.82 SUCCESS"
  echo
  echo "REGISTRY INPUT    : ISOLATED"
  echo "REGISTRY GET      : SNAPSHOT"
  echo "REGISTRY LIST     : SNAPSHOT"
  echo "SERVICE GET       : ISOLATED"
  echo "SERVICE LIST      : ISOLATED"
  echo "SERVICE SELECT    : ISOLATED"
  echo "SERVICE ACTIVE    : ISOLATED"
  echo "SELECTION STATE   : ID BASED"
  echo "RUNTIME INTERNALS : PROTECTED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.82 FAILED"
  echo
  echo "DO NOT CONTINUE TO PATCH000.83"
  echo "UNTIL THE FAILED CONTRACT IS DIAGNOSED."
  echo "========================================"
fi

echo
echo "MODIFIED:"
echo "  $REGISTRY"
echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceRuntimeOwner"
echo "  WorkspaceService"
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
echo "PATCH000.83 — WORKSPACE OUTPUT ISOLATION LIFECYCLE VERIFICATION"

echo
echo "========================================"
echo " PATCH000.82 SELESAI"
echo "========================================"

exit "$FAILED"
