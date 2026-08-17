#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.80 — WORKSPACE REGISTRY INPUT ISOLATION SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00080"
BACKUP_DIR=".patch-backups/PATCH000.80"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-registry-input-isolation-semantics.test.ts"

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
  > "$LOG_DIR/pre-tsc.log" 2>&1 || true

PRE_TS_ERRORS="$(
  grep -c "error TS" "$LOG_DIR/pre-tsc.log" || true
)"

DEV_HTTP="$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TS_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] BACKUP"

cp "$REGISTRY" \
  "$BACKUP_DIR/WorkspaceRegistry.ts"

echo "✓ WorkspaceRegistry backed up"

echo
echo "[3/9] INSTALL INPUT ISOLATION SEMANTICS"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/shared/workspace/registry/WorkspaceRegistry.ts"
)

text = path.read_text()

old = """    this.workspaces.set(
      workspace.id,
      workspace,
    )
"""

new = """    const snapshot: Workspace = {
      ...workspace,
    }

    this.workspaces.set(
      snapshot.id,
      snapshot,
    )
"""

if old not in text:
    raise SystemExit(
        "ERROR: expected registry registration block not found"
    )

text = text.replace(
    old,
    new,
    1,
)

path.write_text(text)
PY

echo "✓ registry input snapshot installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

sed -n '1,220p' "$REGISTRY"

REGISTRY_SNAPSHOT_REFS="$(
  grep -Ec \
    'const snapshot' \
    "$REGISTRY" || true
)"

REGISTRY_SPREAD_REFS="$(
  grep -Ec \
    '\.\.\.workspace' \
    "$REGISTRY" || true
)"

DIRECT_STORE_REFS="$(
  grep -Ec \
    'workspace\.id,[[:space:]]*$' \
    "$REGISTRY" || true
)"

echo
echo "Registry snapshot refs : $REGISTRY_SNAPSHOT_REFS"
echo "Registry spread refs   : $REGISTRY_SPREAD_REFS"
echo "Direct store refs      : $DIRECT_STORE_REFS"

echo
echo "[5/9] CREATE INPUT ISOLATION HARNESS"

cat > "$TEST_FILE" <<'TEST'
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
  WorkspaceRegistry,
} from "../registry"

import {
  WorkspaceRuntimeOwner,
} from "../runtime"

function createWorkspaces(): Workspace[] {
  return [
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
}

let owner:
  WorkspaceRuntimeOwner | null = null

afterEach(() => {
  owner?.reset()
  owner = null
})

describe(
  "Workspace registry input isolation semantics",
  () => {
    it(
      "registry stores a snapshot instead of caller object identity",
      () => {
        const registry =
          new WorkspaceRegistry()

        const workspace: Workspace = {
          id: "alpha",
          name: "Alpha",
          enabled: true,
        }

        registry.register(workspace)

        expect(
          registry.get("alpha"),
        ).not.toBe(workspace)

        expect(
          registry.get("alpha"),
        ).toEqual(workspace)
      },
    )

    it(
      "caller name mutation does not alter registered workspace",
      () => {
        const registry =
          new WorkspaceRegistry()

        const workspace: Workspace = {
          id: "alpha",
          name: "Alpha",
          enabled: true,
        }

        registry.register(workspace)

        ;(
          workspace as {
            name: string
          }
        ).name =
          "Mutated Alpha"

        expect(
          registry.get("alpha")?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "caller enabled mutation does not alter registered workspace",
      () => {
        const registry =
          new WorkspaceRegistry()

        const workspace: Workspace = {
          id: "alpha",
          name: "Alpha",
          enabled: true,
        }

        registry.register(workspace)

        ;(
          workspace as {
            enabled: boolean
          }
        ).enabled =
          false

        expect(
          registry.get("alpha")?.enabled,
        ).toBe(true)
      },
    )

    it(
      "runtime isolates caller workspace object mutation",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        ;(
          workspaces[0] as {
            name: string
          }
        ).name =
          "External Mutation"

        expect(
          runtime.service.get(
            "alpha",
          )?.name,
        ).toBe("Alpha")
      },
    )

    it(
      "caller enabled mutation cannot change runtime selection behavior",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        ;(
          workspaces[0] as {
            enabled: boolean
          }
        ).enabled =
          false

        expect(
          runtime.service.select(
            "alpha",
          ).id,
        ).toBe("alpha")

        expect(
          runtime.service.getActive()?.enabled,
        ).toBe(true)
      },
    )

    it(
      "caller array append remains isolated from runtime membership",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        workspaces.push({
          id: "gamma",
          name: "Gamma",
          enabled: true,
        })

        expect(
          runtime.service.get("gamma"),
        ).toBeUndefined()

        expect(
          runtime.service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "caller array removal remains isolated from runtime membership",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        workspaces.splice(0, 1)

        expect(
          runtime.service.get("alpha"),
        ).toBeDefined()

        expect(
          runtime.service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "duplicate ID protection remains intact",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register({
          id: "alpha",
          name: "Alpha",
          enabled: true,
        })

        expect(
          () =>
            registry.register({
              id: "alpha",
              name: "Other Alpha",
              enabled: true,
            }),
        ).toThrow(
          "Workspace already registered: alpha",
        )
      },
    )

    it(
      "service reads still expose registry object identity",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        expect(
          runtime.service.get("alpha"),
        ).toBe(
          runtime.registry.get("alpha"),
        )
      },
    )

    it(
      "mutation through service read remains a separate output isolation concern",
      () => {
        const workspaces =
          createWorkspaces()

        owner =
          new WorkspaceRuntimeOwner()

        const runtime =
          owner.getRuntime(workspaces)

        const workspace =
          runtime.service.get(
            "alpha",
          )

        expect(workspace).toBeDefined()

        ;(
          workspace as {
            name: string
          }
        ).name =
          "Internal Exposure"

        expect(
          runtime.registry.get(
            "alpha",
          )?.name,
        ).toBe(
          "Internal Exposure",
        )
      },
    )
  },
)
TEST

echo "✓ input isolation harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

DISCOVERED="$(
  grep -c \
    'workspace-registry-input-isolation-semantics.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$LOG_DIR/vitest.log" 2>&1

TEST_EXIT=$?

echo
cat "$LOG_DIR/vitest.log"

echo
echo "Vitest exit : $TEST_EXIT"

cleanup
trap - EXIT

echo "✓ temporary input isolation harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1 || true

TS_ERRORS="$(
  grep -c "error TS" "$LOG_DIR/tsc.log" || true
)"

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP_FINAL="$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    --max-time 2 \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)"

[ -n "$DEV_HTTP_FINAL" ] ||
  DEV_HTTP_FINAL="000"

RUNTIME_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
    2>/dev/null |
  grep -v '__tests__' |
  wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src \
    2>/dev/null |
  grep -v '__tests__' |
  wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src \
    2>/dev/null |
  grep -v '__tests__' |
  wc -l
)"

ENGINE_RESET_REFS="$(
  grep -Ec \
    'workspaceRuntimeOwner\.reset\(' \
    "$ENGINE" || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -Ec \
    'new Workspace(Runtime|Registry|Service)|workspaceRuntimeOwner\.getRuntime' \
    "$ROOT" || true
)"

echo "Dev HTTP status          : $DEV_HTTP_FINAL"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.80 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP_FINAL"

echo
echo "Registry snapshot refs    : $REGISTRY_SNAPSHOT_REFS"
echo "Registry spread refs      : $REGISTRY_SPREAD_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

PASS=1

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
  PASS=0
fi

if [ "$DISCOVERED" -eq 10 ]; then
  echo "✓ 10 INPUT ISOLATION TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS, FOUND $DISCOVERED"
  PASS=0
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ INPUT ISOLATION SEMANTICS PASS"
else
  echo "⚠ INPUT ISOLATION TESTS FAILED"
  PASS=0
fi

if [ "$REGISTRY_SNAPSHOT_REFS" -ge 1 ] &&
   [ "$REGISTRY_SPREAD_REFS" -ge 1 ]; then
  echo "✓ REGISTRY TAKES INPUT SNAPSHOT"
else
  echo "⚠ REGISTRY INPUT SNAPSHOT NOT VERIFIED"
  PASS=0
fi

if [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS: $TS_ERRORS"
  PASS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  PASS=0
fi

if [ "$DEV_HTTP_FINAL" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP_FINAL"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION PATH COUNT: $RUNTIME_CREATIONS"
  PASS=0
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
  PASS=0
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
  PASS=0
fi

echo

if [ "$PASS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.80 SUCCESS"
  echo
  echo "CALLER ARRAY      : ISOLATED"
  echo "CALLER OBJECT     : ISOLATED"
  echo "REGISTRY INPUT    : SNAPSHOT"
  echo "REGISTRY OUTPUT   : CURRENTLY EXPOSED"
  echo "SERVICE OUTPUT    : CURRENTLY EXPOSED"
  echo "RUNTIME OWNERSHIP : PRESERVED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.80 FAILED"
  echo
  echo "DO NOT CONTINUE TO OUTPUT ISOLATION"
  echo "UNTIL THIS PATCH IS DIAGNOSED."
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
echo "PATCH000.81 — WORKSPACE REGISTRY OUTPUT ISOLATION CONTRACT"

echo
echo "========================================"
echo " PATCH000.80 SELESAI"
echo "========================================"
