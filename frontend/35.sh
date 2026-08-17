#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.35 — PLATFORM PROVIDER RUNTIME TEST"
echo "========================================"

OUT="/tmp/patch00035"
TEST_DIR="src/shared/platform/__tests__"
TEST="$TEST_DIR/platform-provider-runtime.test.tsx"

rm -rf "$OUT"
mkdir -p "$OUT" "$TEST_DIR"

cleanup() {
  rm -f "$TEST"
}

trap cleanup EXIT

echo
echo "[1/7] CREATE TEMPORARY PROVIDER TEST"

cat > "$TEST" <<'TEST'
// @vitest-environment jsdom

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
} from "../index"

function Probe() {
  const {
    state,
    services,
  } = usePlatform()

  return (
    <div>
      <span data-testid="status">
        {state.status}
      </span>

      <span data-testid="error">
        {state.error?.message ?? "none"}
      </span>

      <span data-testid="registry">
        {services.registry
          ? "available"
          : "missing"}
      </span>

      <span data-testid="manager">
        {services.manager
          ? "available"
          : "missing"}
      </span>
    </div>
  )
}

afterEach(() => {
  cleanup()
})

describe(
  "PlatformProvider runtime",
  () => {
    it(
      "reaches ready and exposes services",
      async () => {
        render(
          <PlatformProvider>
            <Probe />
          </PlatformProvider>,
        )

        await waitFor(() => {
          expect(
            screen.getByTestId("status")
              .textContent,
          ).toBe("ready")
        })

        expect(
          screen.getByTestId("error")
            .textContent,
        ).toBe("none")

        expect(
          screen.getByTestId("registry")
            .textContent,
        ).toBe("available")

        expect(
          screen.getByTestId("manager")
            .textContent,
        ).toBe("available")
      },
    )

    it(
      "survives React StrictMode lifecycle",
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
              screen.getByTestId("status")
                .textContent,
            ).toBe("ready")
          },
          {
            timeout: 3000,
          },
        )

        expect(
          screen.getByTestId("error")
            .textContent,
        ).toBe("none")

        expect(
          screen.getByTestId("registry")
            .textContent,
        ).toBe("available")

        expect(
          screen.getByTestId("manager")
            .textContent,
        ).toBe("available")
      },
    )
  },
)
TEST

echo "✓ temporary provider runtime test created"


echo
echo "[2/7] TEST DISCOVERY"

set +e

npx vitest list "$TEST" \
  > "$OUT/list.log" 2>&1

LIST_EXIT=$?

set -e

cat "$OUT/list.log"

echo
echo "Vitest list exit : $LIST_EXIT"


echo
echo "[3/7] EXECUTE PROVIDER TEST"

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
    | awk '{print $1}'
)

FAILED=$(
  grep -Eo '[0-9]+ failed' \
    "$OUT/test.log" \
    | tail -1 \
    | awk '{print $1}'
)

[ -n "$PASSED" ] || PASSED=0
[ -n "$FAILED" ] || FAILED=0

echo
echo "Vitest exit : $TEST_EXIT"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"


echo
echo "[4/7] REMOVE TEMPORARY TEST"

rm -f "$TEST"
trap - EXIT

echo "✓ temporary test removed"


echo
echo "[5/7] TYPESCRIPT GATE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

echo "TypeScript errors : $TSC_ERRORS"


echo
echo "[6/7] ROOT + DEV GATE"

HTTP_STATUS=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

IMPORT_REFS=$(
  grep -cE \
    '^[[:space:]]*PlatformProvider,' \
    src/main.tsx || true
)

OPEN_REFS=$(
  grep -c \
    '<PlatformProvider>' \
    src/main.tsx || true
)

CLOSE_REFS=$(
  grep -c \
    '</PlatformProvider>' \
    src/main.tsx || true
)

echo "Dev HTTP status        : $HTTP_STATUS"
echo "Platform import refs   : $IMPORT_REFS"
echo "Platform opening refs  : $OPEN_REFS"
echo "Platform closing refs  : $CLOSE_REFS"


echo
echo "[7/7] RESULT"

echo
echo "========================================"
echo " PATCH000.35 RESULT"
echo "========================================"

echo "Test discovery exit    : $LIST_EXIT"
echo "Test execution exit    : $TEST_EXIT"
echo "Tests passed           : $PASSED"
echo "Tests failed           : $FAILED"
echo "TypeScript errors      : $TSC_ERRORS"
echo "Dev HTTP status        : $HTTP_STATUS"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ PROVIDER RUNTIME TESTS PASS" \
  || echo "⚠ PROVIDER RUNTIME TEST FAILED"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

if \
  [ "$IMPORT_REFS" -eq 1 ] && \
  [ "$OPEN_REFS" -eq 1 ] && \
  [ "$CLOSE_REFS" -eq 1 ]
then
  echo "✓ PLATFORM ROOT CONTRACT INTACT"
else
  echo "⚠ PLATFORM ROOT CONTRACT CHANGED"
fi

echo
echo "TEST CONTRACTS:"
echo "  Provider reaches ready"
echo "  Provider exposes registry"
echo "  Provider exposes manager"
echo "  Provider reports no initialization error"
echo "  StrictMode lifecycle reaches ready"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$OUT"

echo
echo "========================================"

if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ]
then
  echo "✓ PATCH000.35 SUCCESS"
  echo
  echo "NEXT:"
  echo "PATCH000.36 — PLATFORM ENGINE ACTIVATION READINESS"
else
  echo "⚠ PATCH000.35 REQUIRES ANALYSIS"
  echo
  echo "DO NOT MODIFY PLATFORM PROVIDER YET"
fi

echo "========================================"
echo " PATCH000.35 SELESAI"
echo "========================================"
