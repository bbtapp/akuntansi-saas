#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.38V — CORE ACTIVATION FINAL VERIFICATION"
echo "========================================"

OUT="/tmp/patch00038v"
TEST_DIR="src/shared/platform/__tests__"
TEST="$TEST_DIR/core-activation-final.test.tsx"

rm -rf "$OUT"
mkdir -p "$OUT" "$TEST_DIR"

cleanup() {
  rm -f "$TEST"
}

trap cleanup EXIT


echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/pre-tsc.log" 2>&1 || true

PRE_TSC=$(
  grep -c 'error TS' \
    "$OUT/pre-tsc.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $PRE_TSC"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$OUT/pre-tsc.log"
  echo "✗ TypeScript baseline not clean"
  exit 1
fi


echo
echo "[2/8] ACTIVATION CONTRACT AUDIT"

echo
echo "--- default manifests ---"
cat src/shared/platform/bootstrap/defaultManifests.ts

echo
echo "--- CoreEngine ---"
cat src/shared/platform/engines/core/CoreEngine.ts

echo
echo "--- PlatformRuntime ---"
cat src/shared/platform/runtime/PlatformRuntime.ts

CORE_MANIFEST_REFS=$(
  grep -c 'id: "core"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

REGISTER_REFS=$(
  grep -c 'defaultManifests' \
    src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
    || true
)

QUEUE_REFS=$(
  grep -c 'private lifecycle' \
    src/shared/platform/runtime/PlatformRuntime.ts \
    || true
)

echo
echo "Core manifest refs : $CORE_MANIFEST_REFS"
echo "Manifest wiring    : $REGISTER_REFS"
echo "Lifecycle queue    : $QUEUE_REFS"


echo
echo "[3/8] CREATE FINAL TEST HARNESS"

cat > "$TEST" <<'TEST'
/* @vitest-environment jsdom */

import {
  StrictMode,
} from "react"

import {
  cleanup,
  render,
  screen,
  waitFor,
} from "@testing-library/react"

import {
  afterEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  PlatformProvider,
  usePlatform,
} from "@/shared/platform"

import {
  PlatformBootstrap,
  defaultManifests,
} from "@/shared/platform/bootstrap"

import {
  PlatformRuntime,
} from "@/shared/platform/runtime"

function Probe() {
  const {
    state,
    services,
  } = usePlatform()

  const core =
    services.registry.get("core")

  return (
    <div>
      <span data-testid="status">
        {state.status}
      </span>

      <span data-testid="error">
        {state.error?.message ?? "none"}
      </span>

      <span data-testid="core">
        {core?.id ?? "missing"}
      </span>

      <span data-testid="core-name">
        {core?.name ?? "missing"}
      </span>
    </div>
  )
}

afterEach(() => {
  cleanup()
})

describe(
  "Core activation final verification",
  () => {
    it(
      "activates CoreEngine through PlatformProvider",
      async () => {
        render(
          <PlatformProvider>
            <Probe />
          </PlatformProvider>,
        )

        await waitFor(() => {
          expect(
            screen
              .getByTestId("status")
              .textContent,
          ).toBe("ready")
        })

        expect(
          screen
            .getByTestId("error")
            .textContent,
        ).toBe("none")

        expect(
          screen
            .getByTestId("core")
            .textContent,
        ).toBe("core")

        expect(
          screen
            .getByTestId("core-name")
            .textContent,
        ).toBe("Core Engine")
      },
    )

    it(
      "remains ready under React StrictMode",
      async () => {
        render(
          <StrictMode>
            <PlatformProvider>
              <Probe />
            </PlatformProvider>
          </StrictMode>,
        )

        await waitFor(
          () => {
            expect(
              screen
                .getByTestId("status")
                .textContent,
            ).toBe("ready")
          },
          {
            timeout: 3000,
          },
        )

        expect(
          screen
            .getByTestId("error")
            .textContent,
        ).toBe("none")

        expect(
          screen
            .getByTestId("core")
            .textContent,
        ).toBe("core")
      },
    )

    it(
      "supports start stop start lifecycle",
      async () => {
        const bootstrap =
          new PlatformBootstrap()

        bootstrap.registerMany(
          defaultManifests,
        )

        const runtime =
          new PlatformRuntime(
            bootstrap,
          )

        await runtime.start()

        expect(
          runtime.isStarted,
        ).toBe(true)

        expect(
          bootstrap.isInitialized,
        ).toBe(true)

        expect(
          bootstrap.registry.get("core")?.id,
        ).toBe("core")

        await runtime.stop()

        expect(
          runtime.isStarted,
        ).toBe(false)

        expect(
          bootstrap.isInitialized,
        ).toBe(false)

        expect(
          bootstrap.registry.get("core"),
        ).toBeUndefined()

        await runtime.start()

        expect(
          runtime.isStarted,
        ).toBe(true)

        expect(
          bootstrap.isInitialized,
        ).toBe(true)

        expect(
          bootstrap.registry.get("core")?.id,
        ).toBe("core")

        await runtime.stop()
      },
    )

    it(
      "serializes overlapping stop and restart",
      async () => {
        const bootstrap =
          new PlatformBootstrap()

        bootstrap.registerMany(
          defaultManifests,
        )

        const runtime =
          new PlatformRuntime(
            bootstrap,
          )

        await runtime.start()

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
          bootstrap.isInitialized,
        ).toBe(true)

        expect(
          bootstrap.registry.get("core")?.id,
        ).toBe("core")

        await runtime.stop()
      },
    )
  },
)
TEST

echo "✓ final verification harness created"


echo
echo "[4/8] TEST DISCOVERY"

set +e

npx vitest list "$TEST" \
  > "$OUT/list.log" 2>&1

LIST_EXIT=$?

set -e

cat "$OUT/list.log"

echo
echo "Vitest list exit : $LIST_EXIT"


echo
echo "[5/8] EXECUTE FINAL TESTS"

set +e

npx vitest run "$TEST" \
  --reporter=verbose \
  > "$OUT/test.log" 2>&1

TEST_EXIT=$?

set -e

cat "$OUT/test.log"

PASSED=$(
  grep -Eo '[0-9]+ passed' \
    "$OUT/test.log" \
    | tail -1 \
    | awk '{print $1}' || true
)

FAILED=$(
  grep -Eo '[0-9]+ failed' \
    "$OUT/test.log" \
    | tail -1 \
    | awk '{print $1}' || true
)

[ -n "$PASSED" ] || PASSED=0
[ -n "$FAILED" ] || FAILED=0

echo
echo "Vitest exit : $TEST_EXIT"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"


echo
echo "[6/8] REMOVE TEMPORARY HARNESS"

cleanup
trap - EXIT

echo "✓ temporary verification removed"


echo
echo "[7/8] FINAL ENGINEERING GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

set +e

npm run build \
  > "$OUT/build.log" 2>&1

BUILD_EXIT=$?

set -e

HTTP_FINAL=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_FINAL" ] ||
  HTTP_FINAL="000"

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo "TypeScript errors    : $TSC_ERRORS"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $HTTP_FINAL"
echo "Empty Platform files : $EMPTY"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.38V RESULT"
echo "========================================"

echo "Test discovery exit  : $LIST_EXIT"
echo "Test execution exit  : $TEST_EXIT"
echo "Tests passed         : $PASSED"
echo "Tests failed         : $FAILED"
echo "TypeScript errors    : $TSC_ERRORS"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $HTTP_FINAL"
echo "Empty Platform files : $EMPTY"
echo "Core manifest refs   : $CORE_MANIFEST_REFS"
echo "Lifecycle queue refs : $QUEUE_REFS"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ CORE ACTIVATION TESTS PASS" \
  || echo "⚠ CORE ACTIVATION TESTS FAILED"

[ "$PASSED" -eq 4 ] \
  && echo "✓ ALL 4 CONTRACTS VERIFIED" \
  || echo "⚠ EXPECTED 4 PASSED TESTS"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED"

[ "$HTTP_FINAL" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_FINAL"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

echo
echo "VERIFIED CONTRACTS:"
echo "  Core manifest activation"
echo "  Provider reaches ready"
echo "  Core registry availability"
echo "  React StrictMode lifecycle"
echo "  start -> stop -> start"
echo "  overlapping stop -> restart serialization"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$OUT"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.39 — ENGINE ACTIVATION HARDENING"

echo "========================================"
echo " PATCH000.38V SELESAI"
echo "========================================"
