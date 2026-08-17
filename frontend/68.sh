#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.68 — WORKSPACE CONFIGURATION IDENTITY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00068"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
RUNTIME="src/shared/workspace/runtime/WorkspaceRuntime.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-configuration-identity-contract.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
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
echo "[2/9] CURRENT OWNER CONTRACT"

if [ -f "$OWNER" ]; then
  cat "$OWNER"
else
  echo "✗ WorkspaceRuntimeOwner missing"
  exit 1
fi

OWNER_RUNTIME_CREATION=$(
  grep -c \
    'new WorkspaceRuntime(' \
    "$OWNER" \
    2>/dev/null || true
)

OWNER_GET_RUNTIME=$(
  grep -c \
    'getRuntime(' \
    "$OWNER" \
    2>/dev/null || true
)

OWNER_PEEK=$(
  grep -c \
    'peek' \
    "$OWNER" \
    2>/dev/null || true
)

OWNER_RESET=$(
  grep -c \
    'reset' \
    "$OWNER" \
    2>/dev/null || true
)

echo
echo "Owner runtime creation : $OWNER_RUNTIME_CREATION"
echo "Owner getRuntime refs  : $OWNER_GET_RUNTIME"
echo "Owner peek refs        : $OWNER_PEEK"
echo "Owner reset refs       : $OWNER_RESET"

echo
echo "[3/9] CONSUMER CONFIGURATION AUDIT"

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$PROVIDER" \
    2>/dev/null || true
)

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    "$ENGINE" \
    2>/dev/null || true
)

PROVIDER_DEFAULT_CONFIG=$(
  grep -c \
    'defaultWorkspaces' \
    "$PROVIDER" \
    2>/dev/null || true
)

ENGINE_DEFAULT_CONFIG=$(
  grep -c \
    'defaultWorkspaces' \
    "$ENGINE" \
    2>/dev/null || true
)

echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Provider default refs     : $PROVIDER_DEFAULT_CONFIG"
echo "Engine default refs       : $ENGINE_DEFAULT_CONFIG"

echo
echo "[4/9] CREATE IDENTITY CONTRACT HARNESS"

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

describe(
  "Workspace configuration identity contract",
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
      "first configuration creates canonical runtime",
      () => {
        const runtime =
          owner.getRuntime(
            configurationA,
          )

        expect(runtime).toBe(
          owner.peek(),
        )

        expect(
          runtime.service
            .list()
            .map(
              workspace =>
                workspace.id,
            ),
        ).toEqual([
          "alpha",
        ])
      },
    )

    it(
      "same configuration reference resolves same runtime",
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
      "equivalent configuration resolves existing runtime",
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

        expect(
          second.service
            .list()
            .map(
              workspace =>
                workspace.id,
            ),
        ).toEqual([
          "alpha",
        ])
      },
    )

    it(
      "different later configuration currently resolves existing runtime",
      () => {
        const first =
          owner.getRuntime(
            configurationA,
          )

        const second =
          owner.getRuntime(
            configurationB,
          )

        expect(second).toBe(first)

        expect(
          second.service.get(
            "alpha",
          ),
        ).toBeDefined()

        expect(
          second.service.get(
            "beta",
          ),
        ).toBeUndefined()
      },
    )

    it(
      "first configuration wins runtime contents",
      () => {
        const runtime =
          owner.getRuntime(
            configurationB,
          )

        owner.getRuntime(
          configurationA,
        )

        expect(
          runtime.service
            .list()
            .map(
              workspace =>
                workspace.id,
            ),
        ).toEqual([
          "beta",
        ])

        expect(
          runtime.service.get(
            "alpha",
          ),
        ).toBeUndefined()
      },
    )

    it(
      "reset allows a new configuration to establish identity",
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

        expect(
          second.service.get(
            "alpha",
          ),
        ).toBeUndefined()
      },
    )
  },
)
EOF

echo "✓ identity contract harness created"

echo
echo "[5/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/test-list.log" 2>&1
LIST_EXIT=$?

cat "$LOG_DIR/test-list.log"

TESTS_DISCOVERED=$(
  grep -c \
    'workspace-configuration-identity-contract.test.ts' \
    "$LOG_DIR/test-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TESTS_DISCOVERED"

echo
echo "[6/9] EXECUTE IDENTITY CONTRACT TESTS"

npx vitest run \
  "$TEST_FILE" \
  --environment node \
  --reporter verbose \
  > "$LOG_DIR/test.log" 2>&1
TEST_EXIT=$?

cat "$LOG_DIR/test.log"

echo
echo "Vitest exit : $TEST_EXIT"

echo
echo "[7/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

echo "✓ temporary identity harness removed"

echo
echo "[8/9] ENGINEERING + OWNERSHIP GATES"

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
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c -E \
    'new WorkspaceRuntime|new WorkspaceRegistry|new WorkspaceService' \
    src/main.tsx \
    2>/dev/null || true
)

echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.68 RESULT"
echo "========================================"
echo "Pre TypeScript errors     : $PRE_TS_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TESTS_DISCOVERED"
echo "Test execution exit       : $TEST_EXIT"
echo "TypeScript errors         : $TS_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"
echo
echo "Owner runtime creation    : $OWNER_RUNTIME_CREATION"
echo "Owner getRuntime refs     : $OWNER_GET_RUNTIME"
echo "Provider getRuntime refs  : $PROVIDER_GET_RUNTIME"
echo "Engine getRuntime refs    : $ENGINE_GET_RUNTIME"
echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"
echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 6 ]; then
  echo "✓ 6 IDENTITY TESTS DISCOVERED"
else
  echo "⚠ IDENTITY TEST DISCOVERY FAILED"
fi

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ CURRENT CONFIGURATION IDENTITY VERIFIED"
else
  echo "⚠ CONFIGURATION IDENTITY CONTRACT FAILED"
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
echo "CURRENT IDENTITY SEMANTICS:"
echo
echo "  first getRuntime(config A)"
echo "        ↓"
echo "  config A establishes runtime"
echo "        ↓"
echo "  later getRuntime(config A)"
echo "        ↓"
echo "  same runtime"
echo
echo "  later getRuntime(config B)"
echo "        ↓"
echo "  same runtime"
echo "        ↓"
echo "  config B currently ignored"
echo
echo "  reset()"
echo "        ↓"
echo "  next configuration may establish"
echo "  a new runtime identity"
echo

if [ "$LIST_EXIT" -eq 0 ] &&
   [ "$TESTS_DISCOVERED" -eq 6 ] &&
   [ "$TEST_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ] &&
   [ "$BUILD_EXIT" -eq 0 ] &&
   [ "$DEV_HTTP" = "200" ] &&
   [ "$RUNTIME_CREATIONS" -eq 1 ] &&
   [ "$REGISTRY_CREATIONS" -eq 1 ] &&
   [ "$SERVICE_CREATIONS" -eq 1 ] &&
   [ "$ENGINE_RESET_REFS" -eq 0 ] &&
   [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then

  echo "========================================"
  echo "✓ PATCH000.68 SUCCESS"
  echo
  echo "CONFIG IDENTITY : CURRENT BEHAVIOR VERIFIED"
  echo "FIRST CONFIG    : CANONICAL"
  echo "LATER CONFIG    : CURRENTLY IGNORED"
  echo "RUNTIME PATH    : SINGLE"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.68 FAILED"
  echo
  echo "DO NOT MODIFY PRODUCTION SOURCE."
  echo "DIAGNOSE THE FAILED CONTRACT FIRST."
  echo "========================================"
fi

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "main.tsx MODIFIED          : NO"
echo
echo "NEXT AFTER REVIEW:"
echo "PATCH000.69 — WORKSPACE CONFIGURATION IDENTITY SEMANTICS"
echo
echo "Logs:"
echo "$LOG_DIR"

echo
echo "========================================"
echo " PATCH000.68 SELESAI"
echo "========================================"

exit 0
