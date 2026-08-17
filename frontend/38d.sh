#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.38D — STRICTMODE FAILURE DIAGNOSTIC"
echo "========================================"

OUT="/tmp/patch00038d"
TEST_DIR="src/shared/platform/__tests__"
TEST="$TEST_DIR/strictmode-diagnostic.test.tsx"

rm -rf "$OUT"
mkdir -p "$OUT" "$TEST_DIR"

cleanup() {
  rm -f "$TEST"
}

trap cleanup EXIT


echo
echo "[1/6] CURRENT LIFECYCLE SOURCE"

for FILE in \
  src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
  src/shared/platform/runtime/PlatformRuntime.ts \
  src/shared/platform/bootstrap/PlatformBootstrap.ts \
  src/shared/platform/registry/DefaultEngineManager.ts \
  src/shared/platform/loaders/EngineLoader.ts
do
  echo
  echo "===== $FILE ====="
  sed -n '1,360p' "$FILE"
done


echo
echo "[2/6] CREATE DIAGNOSTIC TEST"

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
    </div>
  )
}

afterEach(() => {
  cleanup()
})

describe(
  "Platform StrictMode diagnostic",
  () => {
    it(
      "captures final StrictMode state",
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
            const status =
              screen
                .getByTestId("status")
                .textContent

            expect(
              status === "ready" ||
              status === "error",
            ).toBe(true)
          },
          {
            timeout: 3000,
          },
        )

        const status =
          screen
            .getByTestId("status")
            .textContent

        const error =
          screen
            .getByTestId("error")
            .textContent

        const core =
          screen
            .getByTestId("core")
            .textContent

        console.log(
          "STRICTMODE_FINAL_STATUS:",
          status,
        )

        console.log(
          "STRICTMODE_ERROR:",
          error,
        )

        console.log(
          "STRICTMODE_CORE:",
          core,
        )

        expect(core).toBe("core")
      },
    )
  },
)
TEST

echo "✓ diagnostic test created"


echo
echo "[3/6] RUN STRICTMODE DIAGNOSTIC"

set +e

npx vitest run "$TEST" \
  --reporter=verbose \
  > "$OUT/test.log" 2>&1

TEST_EXIT=$?

set -e

cat "$OUT/test.log"


echo
echo "[4/6] EXTRACT FAILURE STATE"

STATUS=$(
  grep 'STRICTMODE_FINAL_STATUS:' \
    "$OUT/test.log" \
    | tail -1 \
    | sed 's/.*STRICTMODE_FINAL_STATUS:[[:space:]]*//' \
    || true
)

ERROR=$(
  grep 'STRICTMODE_ERROR:' \
    "$OUT/test.log" \
    | tail -1 \
    | sed 's/.*STRICTMODE_ERROR:[[:space:]]*//' \
    || true
)

CORE=$(
  grep 'STRICTMODE_CORE:' \
    "$OUT/test.log" \
    | tail -1 \
    | sed 's/.*STRICTMODE_CORE:[[:space:]]*//' \
    || true
)

echo "Final status : ${STATUS:-unknown}"
echo "Error        : ${ERROR:-unknown}"
echo "Core         : ${CORE:-unknown}"


echo
echo "[5/6] REMOVE DIAGNOSTIC"

rm -f "$TEST"
trap - EXIT

echo "✓ temporary diagnostic removed"


echo
echo "[6/6] BASELINE RECHECK"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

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

echo
echo "========================================"
echo " PATCH000.38D RESULT"
echo "========================================"

echo "Diagnostic exit   : $TEST_EXIT"
echo "Final status      : ${STATUS:-unknown}"
echo "Runtime error     : ${ERROR:-unknown}"
echo "Core registry     : ${CORE:-unknown}"
echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

echo
echo "DIAGNOSTIC ONLY"
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.38D SELESAI"
echo "========================================"
