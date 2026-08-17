#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.84 — WORKSPACE SNAPSHOT IMMUTABILITY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00084"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
CONTRACT="src/shared/workspace/contracts/Workspace.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-snapshot-immutability-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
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
echo "[2/9] CURRENT IMMUTABILITY AUDIT"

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

READONLY_REFS=$(
  grep -c \
    "readonly" \
    "$CONTRACT" \
    2>/dev/null || true
)

echo "Object.freeze refs      : $FREEZE_REFS"
echo "Snapshot function refs  : $SNAPSHOT_FUNCTION_REFS"
echo "Workspace readonly refs : $READONLY_REFS"

echo
echo "[3/9] CURRENT CONTRACT MODEL"

cat <<'MODEL'

Workspace TypeScript contract
          │
          ▼
       readonly
          │
          ▼
compile-time mutation protection

WorkspaceRegistry
          │
          ▼
 snapshotWorkspace()
          │
          ▼
 new object identity
          │
          ├── input isolation   ✓
          ├── output isolation  ✓
          │
          └── Object.freeze     ?

Questions under verification:

A. Are registry input snapshots currently
   frozen at runtime?

B. Are registry.get() snapshots currently
   frozen at runtime?

C. Are registry.list() elements currently
   frozen at runtime?

D. Are service.get() outputs currently
   frozen at runtime?

E. Are service.select() and getActive()
   outputs currently frozen?

F. Does runtime data remain protected even
   though returned snapshots themselves
   are mutable?

PATCH000.84 verifies CURRENT behavior only.
NO production repair is performed.

MODEL

echo
echo "[4/9] CREATE IMMUTABILITY CONTRACT HARNESS"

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
  "Workspace snapshot immutability contract",
  () => {
    it(
      "registry input snapshot is currently not frozen",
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
        ).toBe(false)
      },
    )

    it(
      "registry get snapshot is currently mutable",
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

        workspace.name =
          "Changed"

        expect(
          workspace.name,
        ).toBe("Changed")
      },
    )

    it(
      "mutation of registry get snapshot does not alter internal data",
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

        workspace.name =
          "Changed"

        expect(
          registry.get(
            "alpha",
          )?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "registry list elements are currently not frozen",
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

        expect(
          Object.isFrozen(
            workspace,
          ),
        ).toBe(false)
      },
    )

    it(
      "registry list element is currently mutable",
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

        mutable.enabled =
          false

        expect(
          mutable.enabled,
        ).toBe(false)

        expect(
          registry.get(
            "alpha",
          )?.enabled,
        ).toBe(true)
      },
    )

    it(
      "service get output is currently not frozen",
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
        ).toBe(false)
      },
    )

    it(
      "service get output is mutable without altering runtime data",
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
          ) as MutableWorkspace

        workspace.name =
          "External"

        expect(
          workspace.name,
        ).toBe("External")

        expect(
          runtime.service.get(
            "alpha",
          )?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "service select output is currently not frozen",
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
        ).toBe(false)
      },
    )

    it(
      "mutation of selected output does not alter active workspace state",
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
          ) as MutableWorkspace

        selected.name =
          "External"

        expect(
          runtime.service.getActive()
            ?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "service active output is currently not frozen",
      () => {
        const runtime =
          new WorkspaceRuntime([
            createWorkspace(
              "alpha",
              "Alpha",
            ),
          ])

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
        ).toBe(false)
      },
    )
  },
)
TS

echo "✓ immutability contract harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list \
  "$TEST_FILE" \
  >"$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  grep -c \
    "workspace-snapshot-immutability-contract.test.ts" \
    "$LOG_DIR/list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

echo
echo "[6/9] EXECUTE IMMUTABILITY CONTRACT TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/vitest.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"
trap - EXIT

echo "✓ temporary immutability harness removed"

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
echo " PATCH000.84 RESULT"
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
echo "Workspace readonly refs   : $READONLY_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_COUNT" -eq 10 ] &&
  echo "✓ 10 IMMUTABILITY TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 10 TESTS"

[ "$VITEST_EXIT" -eq 0 ] &&
  echo "✓ CURRENT IMMUTABILITY CONTRACT VERIFIED" ||
  echo "⚠ IMMUTABILITY CONTRACT TESTS FAILED"

[ "$FREEZE_REFS" -eq 0 ] &&
  echo "✓ CURRENT SNAPSHOTS ARE NOT FROZEN" ||
  echo "⚠ RUNTIME FREEZE ALREADY PRESENT"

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
[ "$LIST_EXIT" -eq 0 ] || PASS=0
[ "$TEST_COUNT" -eq 10 ] || PASS=0
[ "$VITEST_EXIT" -eq 0 ] || PASS=0
[ "$TS_ERRORS" -eq 0 ] || PASS=0
[ "$BUILD_EXIT" -eq 0 ] || PASS=0
[ "$FREEZE_REFS" -eq 0 ] || PASS=0
[ "$RUNTIME_CREATIONS" -eq 1 ] || PASS=0
[ "$REGISTRY_CREATIONS" -eq 1 ] || PASS=0
[ "$SERVICE_CREATIONS" -eq 1 ] || PASS=0
[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] || PASS=0
[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] || PASS=0

echo

if [ "$PASS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.84 SUCCESS"
  echo
  echo "TYPESCRIPT READONLY : VERIFIED"
  echo "SNAPSHOT IDENTITY   : ISOLATED"
  echo "SNAPSHOT MUTABILITY : CURRENTLY MUTABLE"
  echo "INTERNAL DATA       : PROTECTED BY COPYING"
  echo "RUNTIME FREEZE      : NOT PRESENT"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.84 FAILED"
  echo
  echo "NO PRODUCTION REPAIR SHOULD BE MADE"
  echo "UNTIL THE FAILED CONTRACT IS DIAGNOSED."
  echo "========================================"
fi

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$LOG_DIR"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.85 — WORKSPACE SNAPSHOT IMMUTABILITY SEMANTICS"

echo
echo "========================================"
echo " PATCH000.84 SELESAI"
echo "========================================"
