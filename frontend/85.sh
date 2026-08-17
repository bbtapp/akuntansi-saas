#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.85 — WORKSPACE SNAPSHOT IMMUTABILITY SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00085"
BACKUP_DIR=".patch-backups/PATCH000.85"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-snapshot-immutability-semantics.test.ts"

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
    "$LOG_DIR/pre-tsc.log" \
    2>/dev/null || true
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
echo "[3/9] INSTALL SNAPSHOT IMMUTABILITY"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/shared/workspace/registry/WorkspaceRegistry.ts"
)

text = path.read_text()

old = '''function snapshotWorkspace(
  workspace: Workspace,
): Workspace {
  return {
    ...workspace,
  }
}
'''

new = '''function snapshotWorkspace(
  workspace: Workspace,
): Workspace {
  return Object.freeze({
    ...workspace,
  })
}
'''

if old not in text:
    raise SystemExit(
        "ERROR: expected snapshotWorkspace implementation not found"
    )

text = text.replace(
    old,
    new,
    1,
)

path.write_text(text)
PY

echo "✓ runtime immutable snapshots installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

sed -n '1,180p' \
  "$REGISTRY"

FREEZE_REFS=$(
  grep -c \
    "Object\.freeze" \
    "$REGISTRY" \
    2>/dev/null || true
)

SNAPSHOT_FUNCTION_REFS=$(
  grep -c \
    "function snapshotWorkspace" \
    "$REGISTRY" \
    2>/dev/null || true
)

SNAPSHOT_CALL_REFS=$(
  grep -c \
    "snapshotWorkspace" \
    "$REGISTRY" \
    2>/dev/null || true
)

echo
echo "Object.freeze refs     : $FREEZE_REFS"
echo "Snapshot function refs : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot total refs    : $SNAPSHOT_CALL_REFS"

if [ "$FREEZE_REFS" -eq 1 ]; then
  echo "✓ RUNTIME FREEZE INSTALLED"
else
  echo "⚠ RUNTIME FREEZE CONTRACT UNEXPECTED"
fi

echo
echo "[5/9] CREATE IMMUTABILITY SEMANTICS HARNESS"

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

type MutableWorkspace = {
  -readonly [
    Key in keyof Workspace
  ]: Workspace[Key]
}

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
  "Workspace snapshot immutability semantics",
  () => {
    it(
      "registry get returns a frozen snapshot",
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

        expect(
          Object.isFrozen(
            workspace,
          ),
        ).toBe(true)
      },
    )

    it(
      "registry get snapshot rejects mutation",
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
          registry.get(
            "alpha",
          ) as MutableWorkspace

        expect(() => {
          workspace.name =
            "Changed"
        }).toThrow()

        expect(
          workspace.name,
        ).toBe("Alpha")
      },
    )

    it(
      "registry list returns frozen workspace snapshots",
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

        const workspaces =
          registry.list()

        expect(
          workspaces.every(
            workspace =>
              Object.isFrozen(
                workspace,
              ),
          ),
        ).toBe(true)
      },
    )

    it(
      "registry list workspace mutation is rejected",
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
          registry.list()[0]

        expect(workspace).toBeDefined()

        const mutable =
          workspace as MutableWorkspace

        expect(() => {
          mutable.enabled =
            false
        }).toThrow()

        expect(
          registry.get(
            "alpha",
          )?.enabled,
        ).toBe(true)
      },
    )

    it(
      "caller object remains separate from frozen registry snapshot",
      () => {
        const caller: MutableWorkspace = {
          id: "alpha",
          name: "Alpha",
          enabled: true,
        }

        const registry =
          new WorkspaceRegistry()

        registry.register(
          caller,
        )

        expect(
          Object.isFrozen(
            caller,
          ),
        ).toBe(false)

        caller.name =
          "Caller Changed"

        expect(
          registry.get(
            "alpha",
          )?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "service get returns a frozen snapshot",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
            ),
          ])

        const workspace =
          runtime.service.get(
            "alpha",
          )

        expect(workspace).toBeDefined()

        expect(
          Object.isFrozen(
            workspace,
          ),
        ).toBe(true)
      },
    )

    it(
      "service list returns frozen workspace snapshots",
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

        const workspaces =
          runtime.service.list()

        expect(
          workspaces.every(
            workspace =>
              Object.isFrozen(
                workspace,
              ),
          ),
        ).toBe(true)
      },
    )

    it(
      "service select returns a frozen snapshot",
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

        expect(
          Object.isFrozen(
            selected,
          ),
        ).toBe(true)
      },
    )

    it(
      "service active returns a frozen snapshot while preserving ID selection",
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

        const active =
          runtime.service.getActive()

        expect(active).not.toBeNull()

        expect(
          Object.isFrozen(
            active,
          ),
        ).toBe(true)

        expect(
          active?.id,
        ).toBe(
          selected.id,
        )

        expect(
          active,
        ).not.toBe(
          selected,
        )
      },
    )

    it(
      "mutation attempts cannot alter canonical runtime data",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
            ),
          ])

        const output =
          runtime.service.get(
            "alpha",
          ) as MutableWorkspace

        expect(() => {
          output.name =
            "External"
        }).toThrow()

        expect(() => {
          output.enabled =
            false
        }).toThrow()

        const current =
          runtime.service.get(
            "alpha",
          )

        expect(
          current?.name,
        ).toBe("Alpha")

        expect(
          current?.enabled,
        ).toBe(true)

        expect(
          runtime.service.select(
            "alpha",
          ).id,
        ).toBe("alpha")
      },
    )
  },
)
TS

echo "✓ immutability semantics harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list \
  "$TEST_FILE" \
  >"$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  grep -c \
    "workspace-snapshot-immutability-semantics.test.ts" \
    "$LOG_DIR/list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"
echo

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/vitest.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"
trap - EXIT

echo "✓ temporary immutability semantics harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  >"$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    "error TS" \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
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
    "new[[:space:]]+WorkspaceRuntime[[:space:]]*\(" \
    src \
    2>/dev/null |
  grep -v "__tests__" |
  wc -l |
  tr -d ' '
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceRegistry[[:space:]]*\(" \
    src/shared/workspace \
    2>/dev/null |
  grep -v "__tests__" |
  wc -l |
  tr -d ' '
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E \
    "new[[:space:]]+WorkspaceService[[:space:]]*\(" \
    src/shared/workspace \
    2>/dev/null |
  grep -v "__tests__" |
  wc -l |
  tr -d ' '
)

ENGINE_OWNER_RESET_REFS=$(
  grep -c \
    "workspaceRuntimeOwner\.reset" \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -cE \
    "new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)[[:space:]]*\(" \
    "$ROOT" \
    2>/dev/null || true
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.85 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Object.freeze refs        : $FREEZE_REFS"
echo "Snapshot function refs    : $SNAPSHOT_FUNCTION_REFS"
echo "Snapshot total refs       : $SNAPSHOT_CALL_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

[ "$FREEZE_REFS" -eq 1 ] &&
  echo "✓ RUNTIME SNAPSHOT FREEZE INSTALLED" ||
  echo "⚠ RUNTIME FREEZE CONTRACT FAILED"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_COUNT" -eq 10 ] &&
  echo "✓ 10 IMMUTABILITY TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 10 TESTS"

[ "$VITEST_EXIT" -eq 0 ] &&
  echo "✓ SNAPSHOT IMMUTABILITY SEMANTICS PASS" ||
  echo "⚠ SNAPSHOT IMMUTABILITY TESTS FAILED"

[ "$TS_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$DEV_HTTP" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $DEV_HTTP"

[ "$RUNTIME_CREATIONS" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" ||
  echo "⚠ RUNTIME CONSTRUCTION PATH CHANGED"

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] &&
  echo "✓ ENGINE PRESERVES SHARED OWNER" ||
  echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] &&
  echo "✓ ROOT OWNERSHIP CLEAN" ||
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"

PASS=1

[ "$PRE_TS_ERRORS" -eq 0 ] || PASS=0
[ "$FREEZE_REFS" -eq 1 ] || PASS=0
[ "$SNAPSHOT_FUNCTION_REFS" -eq 1 ] || PASS=0
[ "$LIST_EXIT" -eq 0 ] || PASS=0
[ "$TEST_COUNT" -eq 10 ] || PASS=0
[ "$VITEST_EXIT" -eq 0 ] || PASS=0
[ "$TS_ERRORS" -eq 0 ] || PASS=0
[ "$BUILD_EXIT" -eq 0 ] || PASS=0
[ "$RUNTIME_CREATIONS" -eq 1 ] || PASS=0
[ "$REGISTRY_CREATIONS" -eq 1 ] || PASS=0
[ "$SERVICE_CREATIONS" -eq 1 ] || PASS=0
[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] || PASS=0
[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] || PASS=0

echo

if [ "$PASS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.85 SUCCESS"
  echo
  echo "REGISTRY INPUT    : SNAPSHOT + FROZEN"
  echo "REGISTRY GET      : SNAPSHOT + FROZEN"
  echo "REGISTRY LIST     : SNAPSHOT + FROZEN"
  echo "SERVICE GET       : SNAPSHOT + FROZEN"
  echo "SERVICE LIST      : SNAPSHOT + FROZEN"
  echo "SERVICE SELECT    : SNAPSHOT + FROZEN"
  echo "SERVICE ACTIVE    : SNAPSHOT + FROZEN"
  echo "CALLER OBJECT     : NOT FROZEN"
  echo "RUNTIME INTERNALS : PROTECTED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.85 FAILED"
  echo
  echo "RESTORE FROM:"
  echo "$BACKUP_DIR/WorkspaceRegistry.ts"
  echo "========================================"
fi

echo
echo "MODIFIED:"
echo "  src/shared/workspace/registry/WorkspaceRegistry.ts"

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
echo "PATCH000.86 — WORKSPACE SNAPSHOT IMMUTABILITY LIFECYCLE VERIFICATION"

echo
echo "========================================"
echo " PATCH000.85 SELESAI"
echo "========================================"
