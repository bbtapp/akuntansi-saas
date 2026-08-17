#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.43R — TEST RESULT COUNTER REPAIR"
echo "========================================"

OUT="/tmp/patch00043r"
TEST_DIR="src/shared/platform/__tests__"
TEST_FILE="$TEST_DIR/workspace-engine-counter.test.ts"

rm -rf "$OUT"
mkdir -p "$OUT" "$TEST_DIR"


echo
echo "[1/7] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

TSC_BEFORE=$(
  grep -c 'error TS' "$OUT/tsc-before.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

echo "TypeScript errors : $TSC_BEFORE"
echo "Dev HTTP status   : $HTTP_STATUS"


echo
echo "[2/7] CREATE VERIFICATION HARNESS"

cat > "$TEST_FILE" <<'EOF'
import {
  describe,
  expect,
  it,
} from "vitest"

import {
  PlatformBootstrap,
  defaultManifests,
} from "../bootstrap"

import {
  CoreEngine,
  WorkspaceEngine,
} from "../engines"

import {
  PlatformRuntime,
} from "../runtime"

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
  "WorkspaceEngine final runtime verification",
  () => {

    it("registers core", async () => {
      const runtime = createRuntime()

      await runtime.start()

      expect(
        runtime.bootstrap.registry.has("core"),
      ).toBe(true)

      await runtime.stop()
    })


    it("registers workspace", async () => {
      const runtime = createRuntime()

      await runtime.start()

      expect(
        runtime.bootstrap.registry.has("workspace"),
      ).toBe(true)

      await runtime.stop()
    })


    it("initializes core", async () => {
      const runtime = createRuntime()

      await runtime.start()

      const core =
        runtime.bootstrap.registry.get("core")

      expect(core).toBeInstanceOf(CoreEngine)

      expect(
        (core as CoreEngine).isInitialized,
      ).toBe(true)

      await runtime.stop()
    })


    it("initializes workspace", async () => {
      const runtime = createRuntime()

      await runtime.start()

      const workspace =
        runtime.bootstrap.registry.get(
          "workspace",
        )

      expect(
        workspace,
      ).toBeInstanceOf(WorkspaceEngine)

      expect(
        (workspace as WorkspaceEngine)
          .isInitialized,
      ).toBe(true)

      await runtime.stop()
    })


    it("supports restart", async () => {
      const runtime = createRuntime()

      await runtime.start()
      await runtime.stop()
      await runtime.start()

      expect(runtime.isStarted).toBe(true)

      expect(
        runtime.bootstrap.registry.has("core"),
      ).toBe(true)

      expect(
        runtime.bootstrap.registry.has(
          "workspace",
        ),
      ).toBe(true)

      await runtime.stop()
    })


    it(
      "serializes stop and restart",
      async () => {
        const runtime = createRuntime()

        await runtime.start()

        await Promise.all([
          runtime.stop(),
          runtime.start(),
        ])

        expect(runtime.isStarted).toBe(true)

        expect(
          runtime.bootstrap.registry.has("core"),
        ).toBe(true)

        expect(
          runtime.bootstrap.registry.has(
            "workspace",
          ),
        ).toBe(true)

        await runtime.stop()
      },
    )
  },
)
EOF

echo "✓ temporary verification created"


echo
echo "[3/7] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1

LIST_EXIT=$?

cat "$OUT/list.log"

DISCOVERED=$(
  grep -c \
    'workspace-engine-counter.test.ts >' \
    "$OUT/list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"


echo
echo "[4/7] EXECUTE TESTS"

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$OUT/test.log" 2>&1

TEST_EXIT=$?

cat "$OUT/test.log"

# Do not count individual ✓ lines.
# Vitest summary is the authoritative result.

SUMMARY_LINE=$(
  grep -E \
    'Tests[[:space:]]+[0-9]+ passed' \
    "$OUT/test.log" \
    | tail -1 || true
)

PASSED=$(
  printf '%s\n' "$SUMMARY_LINE" \
    | sed -nE \
      's/.*Tests[[:space:]]+([0-9]+) passed.*/\1/p'
)

FAILED=$(
  printf '%s\n' "$SUMMARY_LINE" \
    | sed -nE \
      's/.*\|[[:space:]]*([0-9]+) failed.*/\1/p'
)

[ -n "$PASSED" ] || PASSED=0
[ -n "$FAILED" ] || FAILED=0

# A successful Vitest run with:
# "Tests  6 passed (6)"
# has no "failed" fragment.
if [ "$TEST_EXIT" -eq 0 ]; then
  FAILED=0
fi

echo
echo "Vitest exit : $TEST_EXIT"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"


echo
echo "[5/7] REMOVE TEMPORARY HARNESS"

rm -f "$TEST_FILE"

echo "✓ temporary verification removed"


echo
echo "[6/7] ENGINEERING GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc-after.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/tsc-after.log" || true
)

npm run build \
  > "$OUT/build.log" 2>&1

BUILD_EXIT=$?

HTTP_AFTER=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_AFTER" ] || HTTP_AFTER="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"
echo "Dev HTTP status   : $HTTP_AFTER"


echo
echo "[7/7] RESULT"

echo
echo "========================================"
echo " PATCH000.43R RESULT"
echo "========================================"

echo "Test discovery exit : $LIST_EXIT"
echo "Tests discovered    : $DISCOVERED"
echo "Test execution exit : $TEST_EXIT"
echo "Tests passed        : $PASSED"
echo "Tests failed        : $FAILED"
echo "TypeScript errors   : $TSC_ERRORS"
echo "Build exit          : $BUILD_EXIT"
echo "Dev HTTP status     : $HTTP_AFTER"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] &&
  echo "✓ TEST DISCOVERY PASS" ||
  echo "⚠ TEST DISCOVERY FAILED"

[ "$DISCOVERED" -eq 6 ] &&
  echo "✓ 6 TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 6 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ VITEST PASS" ||
  echo "⚠ VITEST FAILED"

[ "$PASSED" -eq 6 ] &&
  echo "✓ ALL 6 TESTS COUNTED" ||
  echo "⚠ TEST COUNTER INVALID"

[ "$FAILED" -eq 0 ] &&
  echo "✓ ZERO FAILED TESTS" ||
  echo "⚠ FAILED TESTS DETECTED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ BUILD FAILED"

[ "$HTTP_AFTER" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_AFTER"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$DISCOVERED" -eq 6 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$PASSED" -eq 6 ] && \
  [ "$FAILED" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ]; then

  echo
  echo "========================================"
  echo "✓ PATCH000.43R SUCCESS"
  echo
  echo "CORE ENGINE      : VERIFIED"
  echo "WORKSPACE ENGINE : VERIFIED"
  echo "TEST COUNTER     : VERIFIED"
  echo "LIFECYCLE        : VERIFIED"
  echo "========================================"

  echo
  echo "NEXT:"
  echo "PATCH000.44 — WORKSPACE ENGINE"
  echo "INTEGRATION READINESS"
fi

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.43R SELESAI"
echo "========================================"
