#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.61R — CANONICAL BOOTSTRAP HARNESS REPAIR"
echo "========================================"

OUT="/tmp/patch00061r"

rm -rf "$OUT"
mkdir -p "$OUT"

TEST_DIR="src/shared/platform/__tests__"
TEST_FILE="$TEST_DIR/workspace-shared-runtime-lifecycle-repair.test.ts"

mkdir -p "$TEST_DIR"

cleanup() {
  rm -f "$TEST_FILE"
}

trap cleanup EXIT

echo
echo "[1/9] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-pre.log" 2>&1 || true

PRE_TS=$(
  grep -c 'error TS' \
    "$OUT/tsc-pre.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $PRE_TS"
echo "Dev HTTP status   : $HTTP_STATUS"

echo
echo "[2/9] VERIFY CANONICAL ACTIVATION CONTRACT"

PROVIDER_DEFAULT_REFS=$(
  grep -c 'defaultManifests' \
    src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
    2>/dev/null || true
)

BOOTSTRAP_REGISTER_REFS=$(
  grep -c 'registerMany' \
    src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
    2>/dev/null || true
)

RUNTIME_INIT_REFS=$(
  grep -c 'bootstrap.initialize' \
    src/shared/platform/runtime/PlatformRuntime.ts \
    2>/dev/null || true
)

BOOTSTRAP_CATALOG_REFS=$(
  grep -c 'this.catalog.getAll' \
    src/shared/platform/bootstrap/PlatformBootstrap.ts \
    2>/dev/null || true
)

echo "Provider default manifests : $PROVIDER_DEFAULT_REFS"
echo "Provider register refs     : $BOOTSTRAP_REGISTER_REFS"
echo "Runtime initialize refs    : $RUNTIME_INIT_REFS"
echo "Bootstrap catalog refs     : $BOOTSTRAP_CATALOG_REFS"

echo
echo "[3/9] CREATE CANONICAL HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  PlatformBootstrap,
  defaultManifests,
} from "../bootstrap"

import {
  PlatformRuntime,
} from "../runtime"

import {
  WorkspaceEngine,
} from "../engines"

import {
  workspaceRuntimeOwner,
} from "../../workspace"

function createPlatformRuntime():
  PlatformRuntime {
  const bootstrap =
    new PlatformBootstrap()

  bootstrap.registerMany(
    defaultManifests,
  )

  return new PlatformRuntime(
    bootstrap,
  )
}

describe(
  "Workspace canonical platform lifecycle",
  () => {
    beforeEach(() => {
      workspaceRuntimeOwner.reset()
    })

    it(
      "activates workspace through registered default manifests",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const engine =
          runtime.bootstrap.registry.get(
            "workspace",
          )

        expect(engine).toBeDefined()
        expect(engine?.id).toBe(
          "workspace",
        )

        await runtime.stop()
      },
    )

    it(
      "resolves canonical workspace runtime",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const engine =
          runtime.bootstrap.registry.get(
            "workspace",
          )

        expect(
          engine,
        ).toBeInstanceOf(
          WorkspaceEngine,
        )

        const workspaceEngine =
          engine as WorkspaceEngine

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        expect(
          workspaceEngine.workspaceRuntime,
        ).toBe(canonical)

        await runtime.stop()
      },
    )

    it(
      "platform stop preserves shared workspace runtime",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        await runtime.stop()

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "platform restart resolves same canonical runtime",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const first =
          workspaceRuntimeOwner.peek()

        expect(first).not.toBeNull()

        await runtime.stop()
        await runtime.start()

        const second =
          workspaceRuntimeOwner.peek()

        expect(second).toBe(first)

        const engine =
          runtime.bootstrap.registry.get(
            "workspace",
          )

        expect(
          engine,
        ).toBeInstanceOf(
          WorkspaceEngine,
        )

        expect(
          (
            engine as WorkspaceEngine
          ).workspaceRuntime,
        ).toBe(first)

        await runtime.stop()
      },
    )

    it(
      "preserves selected workspace across platform restart",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        canonical?.service.select(
          "default",
        )

        expect(
          canonical?.service
            .getActive()?.id,
        ).toBe(
          "default",
        )

        await runtime.stop()
        await runtime.start()

        const restarted =
          workspaceRuntimeOwner.peek()

        expect(restarted).toBe(
          canonical,
        )

        expect(
          restarted?.service
            .getActive()?.id,
        ).toBe(
          "default",
        )

        await runtime.stop()
      },
    )

    it(
      "serializes overlapping stop and restart with canonical runtime",
      async () => {
        const runtime =
          createPlatformRuntime()

        await runtime.start()

        const canonical =
          workspaceRuntimeOwner.peek()

        expect(canonical).not.toBeNull()

        const stop =
          runtime.stop()

        const restart =
          runtime.start()

        await Promise.all([
          stop,
          restart,
        ])

        expect(
          runtime.isStarted,
        ).toBe(true)

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(canonical)

        const engine =
          runtime.bootstrap.registry.get(
            "workspace",
          )

        expect(
          engine,
        ).toBeInstanceOf(
          WorkspaceEngine,
        )

        expect(
          (
            engine as WorkspaceEngine
          ).workspaceRuntime,
        ).toBe(canonical)

        await runtime.stop()
      },
    )
  },
)
TS

echo "✓ canonical lifecycle harness created"

echo
echo "[4/9] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1

LIST_EXIT=$?

cat "$OUT/list.log"

DISCOVERED=$(
  grep -c \
    'workspace-shared-runtime-lifecycle-repair.test.ts' \
    "$OUT/list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"

echo
echo "[5/9] EXECUTE REPAIRED LIFECYCLE TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  2>&1 |
  tee "$OUT/test.log"

TEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $TEST_EXIT"

echo
echo "[6/9] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

echo "✓ temporary harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TS_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

npm run build \
  > "$OUT/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

ENGINE_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    2>/dev/null || true
)

ENGINE_RESET=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    2>/dev/null || true
)

PROVIDER_GET_RUNTIME=$(
  grep -c \
    'workspaceRuntimeOwner.getRuntime' \
    src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx \
    2>/dev/null || true
)

RUNTIME_CREATIONS=$(
  grep -R \
    'new WorkspaceRuntime(' \
    src/shared/workspace \
    src/shared/platform \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null |
  grep -v '__tests__' |
  wc -l |
  tr -d ' '
)

echo "Dev HTTP status          : $HTTP_STATUS"
echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs  : $ENGINE_RESET"
echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Runtime creations total  : $RUNTIME_CREATIONS"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.61R RESULT"
echo "========================================"
echo "Test discovery exit      : $LIST_EXIT"
echo "Tests discovered         : $DISCOVERED"
echo "Test execution exit      : $TEST_EXIT"
echo "TypeScript errors        : $TS_ERRORS"
echo "Build exit               : $BUILD_EXIT"
echo "Dev HTTP status          : $HTTP_STATUS"
echo
echo "Engine getRuntime refs   : $ENGINE_GET_RUNTIME"
echo "Engine owner reset refs  : $ENGINE_RESET"
echo "Provider getRuntime refs : $PROVIDER_GET_RUNTIME"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$DISCOVERED" -eq 6 ] &&
  echo "✓ 6 LIFECYCLE TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 6 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ CANONICAL LIFECYCLE TESTS PASS" ||
  echo "⚠ CANONICAL LIFECYCLE TESTS FAILED"

[ "$TS_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$ENGINE_GET_RUNTIME" -eq 1 ] &&
  echo "✓ ENGINE USES SHARED OWNER" ||
  echo "⚠ ENGINE OWNER CONTRACT INVALID"

[ "$ENGINE_RESET" -eq 0 ] &&
  echo "✓ ENGINE DOES NOT RESET OWNER" ||
  echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$PROVIDER_GET_RUNTIME" -eq 1 ] &&
  echo "✓ PROVIDER USES SHARED OWNER" ||
  echo "⚠ PROVIDER OWNER CONTRACT INVALID"

[ "$RUNTIME_CREATIONS" -eq 1 ] &&
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" ||
  echo "⚠ RUNTIME CONSTRUCTION CONTRACT INVALID"

echo
echo "CANONICAL ACTIVATION:"
echo
echo "  PlatformBootstrap"
echo "        │"
echo "        ├── registerMany(defaultManifests)"
echo "        │"
echo "        ▼"
echo "  PlatformRuntime"
echo "        │"
echo "        └── start()"
echo "              │"
echo "              ▼"
echo "       bootstrap.initialize()"
echo "              │"
echo "              ▼"
echo "       CoreEngine"
echo "              │"
echo "              ▼"
echo "       WorkspaceEngine"
echo "              │"
echo "              ▼"
echo "       shared WorkspaceRuntime"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.62 — WORKSPACE ROOT INTEGRATION READINESS"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.61R SELESAI"
echo "========================================"
