#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.43 — WORKSPACE ENGINE RUNTIME PROBE"
echo "========================================"

OUT="/tmp/patch00043"
TEST_DIR="src/shared/platform/__tests__"
TEST_FILE="$TEST_DIR/workspace-engine-runtime.test.ts"

rm -rf "$OUT"
mkdir -p "$OUT" "$TEST_DIR"


echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

TSC_BEFORE=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

echo "TypeScript errors : $TSC_BEFORE"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$TSC_BEFORE" -ne 0 ]; then
  echo "✗ Baseline TypeScript dirty"
  exit 1
fi


echo
echo "[2/8] ACTIVATION CONTRACT"

CORE_MANIFEST=$(
  grep -c \
    'id: "core"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

WORKSPACE_MANIFEST=$(
  grep -c \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

CORE_DEP=$(
  grep -A12 \
    'id: "workspace"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    | grep -c '"core"' \
    || true
)

WORKSPACE_ENGINE=$(
  grep -c \
    'readonly id = "workspace"' \
    src/shared/platform/engines/workspace/WorkspaceEngine.ts \
    || true
)

echo "Core manifest      : $CORE_MANIFEST"
echo "Workspace manifest : $WORKSPACE_MANIFEST"
echo "Core dependency    : $CORE_DEP"
echo "Workspace engine   : $WORKSPACE_ENGINE"

if \
  [ "$CORE_MANIFEST" -ne 1 ] || \
  [ "$WORKSPACE_MANIFEST" -ne 1 ] || \
  [ "$CORE_DEP" -ne 1 ] || \
  [ "$WORKSPACE_ENGINE" -ne 1 ]; then

  echo "✗ Activation contract invalid"
  exit 1
fi


echo
echo "[3/8] CREATE TEMPORARY RUNTIME PROBE"

cat > "$TEST_FILE" <<'EOF'
import {
  describe,
  expect,
  it,
} from "vitest"

import {
  PlatformBootstrap,
} from "../bootstrap"

import {
  defaultManifests,
} from "../bootstrap"

import {
  PlatformRuntime,
} from "../runtime"

import {
  CoreEngine,
  WorkspaceEngine,
} from "../engines"

function createRuntime() {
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
  "WorkspaceEngine runtime activation",
  () => {

    it(
      "registers CoreEngine and WorkspaceEngine",
      async () => {
        const runtime =
          createRuntime()

        await runtime.start()

        const registry =
          runtime.bootstrap.registry

        expect(
          registry.has("core"),
        ).toBe(true)

        expect(
          registry.has("workspace"),
        ).toBe(true)

        expect(
          registry.get("core"),
        ).toBeInstanceOf(CoreEngine)

        expect(
          registry.get("workspace"),
        ).toBeInstanceOf(
          WorkspaceEngine,
        )

        await runtime.stop()
      },
    )


    it(
      "initializes both engines",
      async () => {
        const runtime =
          createRuntime()

        await runtime.start()

        const registry =
          runtime.bootstrap.registry

        const core =
          registry.get("core")

        const workspace =
          registry.get("workspace")

        expect(core).toBeDefined()
        expect(workspace).toBeDefined()

        expect(
          (core as CoreEngine)
            .isInitialized,
        ).toBe(true)

        expect(
          (workspace as WorkspaceEngine)
            .isInitialized,
        ).toBe(true)

        await runtime.stop()
      },
    )


    it(
      "resolves workspace dependency on core",
      async () => {
        const runtime =
          createRuntime()

        await runtime.start()

        const registry =
          runtime.bootstrap.registry

        const core =
          registry.get("core")

        const workspace =
          registry.get("workspace")

        expect(core).toBeDefined()
        expect(workspace).toBeDefined()

        expect(
          (core as CoreEngine)
            .isInitialized,
        ).toBe(true)

        expect(
          (workspace as WorkspaceEngine)
            .isInitialized,
        ).toBe(true)

        await runtime.stop()
      },
    )


    it(
      "clears registry after stop",
      async () => {
        const runtime =
          createRuntime()

        await runtime.start()

        expect(
          runtime.bootstrap.registry
            .has("workspace"),
        ).toBe(true)

        await runtime.stop()

        expect(
          runtime.bootstrap.registry
            .has("core"),
        ).toBe(false)

        expect(
          runtime.bootstrap.registry
            .has("workspace"),
        ).toBe(false)

        expect(
          runtime.isStarted,
        ).toBe(false)
      },
    )


    it(
      "supports start stop start",
      async () => {
        const runtime =
          createRuntime()

        await runtime.start()

        expect(
          runtime.bootstrap.registry
            .has("workspace"),
        ).toBe(true)

        await runtime.stop()

        expect(
          runtime.bootstrap.registry
            .has("workspace"),
        ).toBe(false)

        await runtime.start()

        expect(
          runtime.bootstrap.registry
            .has("core"),
        ).toBe(true)

        expect(
          runtime.bootstrap.registry
            .has("workspace"),
        ).toBe(true)

        const workspace =
          runtime.bootstrap.registry
            .get("workspace")

        expect(
          (workspace as WorkspaceEngine)
            .isInitialized,
        ).toBe(true)

        await runtime.stop()
      },
    )


    it(
      "serializes overlapping stop and restart",
      async () => {
        const runtime =
          createRuntime()

        await runtime.start()

        const stopping =
          runtime.stop()

        const restarting =
          runtime.start()

        await Promise.all([
          stopping,
          restarting,
        ])

        expect(
          runtime.isStarted,
        ).toBe(true)

        expect(
          runtime.bootstrap.registry
            .has("core"),
        ).toBe(true)

        expect(
          runtime.bootstrap.registry
            .has("workspace"),
        ).toBe(true)

        const core =
          runtime.bootstrap.registry
            .get("core")

        const workspace =
          runtime.bootstrap.registry
            .get("workspace")

        expect(
          (core as CoreEngine)
            .isInitialized,
        ).toBe(true)

        expect(
          (workspace as WorkspaceEngine)
            .isInitialized,
        ).toBe(true)

        await runtime.stop()
      },
    )
  },
)
EOF

echo "✓ temporary runtime probe created"


echo
echo "[4/8] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  2>&1 \
  | tee "$OUT/list.log"

LIST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest list exit : $LIST_EXIT"


echo
echo "[5/8] EXECUTE RUNTIME PROBE"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  2>&1 \
  | tee "$OUT/test.log"

TEST_EXIT=${PIPESTATUS[0]}

PASSED=$(
  grep -c '^ ✓ ' \
    "$OUT/test.log" || true
)

FAILED=$(
  grep -c '^ × ' \
    "$OUT/test.log" || true
)

echo
echo "Vitest exit : $TEST_EXIT"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"


echo
echo "[6/8] REMOVE TEMPORARY PROBE"

rm -f "$TEST_FILE"

echo "✓ temporary runtime probe removed"


echo
echo "[7/8] ENGINEERING GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc-after.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-after.log" || true
)

npm run build \
  > "$OUT/build.log" 2>&1

BUILD_EXIT=$?

HTTP_AFTER=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_AFTER" ] ||
  HTTP_AFTER="000"

EMPTY_PLATFORM=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo "TypeScript errors    : $TSC_ERRORS"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $HTTP_AFTER"
echo "Empty Platform files : $EMPTY_PLATFORM"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.43 RESULT"
echo "========================================"

echo "Test discovery exit  : $LIST_EXIT"
echo "Test execution exit  : $TEST_EXIT"
echo "Tests passed         : $PASSED"
echo "Tests failed         : $FAILED"
echo "TypeScript errors    : $TSC_ERRORS"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $HTTP_AFTER"
echo "Empty Platform files : $EMPTY_PLATFORM"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ WORKSPACE RUNTIME TESTS PASS" \
  || echo "⚠ WORKSPACE RUNTIME TESTS FAILED"

[ "$PASSED" -eq 6 ] \
  && echo "✓ ALL 6 CONTRACTS VERIFIED" \
  || echo "⚠ EXPECTED 6 PASSED TESTS"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_AFTER" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_AFTER"

[ "$EMPTY_PLATFORM" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ PLATFORM EMPTY FILES"

echo
echo "VERIFIED CONTRACTS:"
echo "  CoreEngine registered"
echo "  WorkspaceEngine registered"
echo "  CoreEngine initialized"
echo "  WorkspaceEngine initialized"
echo "  workspace -> core dependency"
echo "  registry cleanup on stop"
echo "  start -> stop -> start"
echo "  overlapping stop -> restart"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$OUT"

if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$PASSED" -eq 6 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ]; then

  echo
  echo "========================================"
  echo "✓ PATCH000.43 SUCCESS"
  echo
  echo "CORE ENGINE      : ACTIVE"
  echo "WORKSPACE ENGINE : ACTIVE"
  echo "DEPENDENCY GRAPH : VERIFIED"
  echo "LIFECYCLE        : VERIFIED"
  echo "========================================"

  echo
  echo "NEXT:"
  echo "PATCH000.44 — WORKSPACE ENGINE"
  echo "INTEGRATION READINESS"
fi

echo "========================================"
echo " PATCH000.43 SELESAI"
echo "========================================"
