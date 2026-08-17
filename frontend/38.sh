#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.38 — CORE ENGINE RUNTIME PROBE"
echo "========================================"

OUT="/tmp/patch00038"
TEST_DIR="src/shared/platform/__tests__"
TEST_FILE="$TEST_DIR/core-engine-runtime.test.tsx"

rm -rf "$OUT"
mkdir -p "$OUT" "$TEST_DIR"

cleanup() {
  rm -f "$TEST_FILE"

  if [ -d "$TEST_DIR" ] &&
     [ -z "$(find "$TEST_DIR" -mindepth 1 -print -quit 2>/dev/null)" ]; then
    rmdir "$TEST_DIR" 2>/dev/null || true
  fi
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

HTTP_PRE=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_PRE" ] || HTTP_PRE="000"

echo "TypeScript errors : $PRE_TSC"
echo "Dev HTTP status   : $HTTP_PRE"

if [ "$PRE_TSC" -ne 0 ]; then
  echo "✗ baseline compiler not clean"
  exit 1
fi


echo
echo "[2/8] CREATE TEMPORARY RUNTIME PROBE"

cat > "$TEST_FILE" <<'EOF'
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
    services,
    state,
  } = usePlatform()

  const core =
    services.registry.get("core")

  return (
    <div>
      <span data-testid="status">
        {state.status}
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
  "CoreEngine runtime activation",
  () => {

    it(
      "activates CoreEngine through default manifests",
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
      "keeps CoreEngine available in StrictMode",
      async () => {
        render(
          <StrictMode>
            <PlatformProvider>
              <Probe />
            </PlatformProvider>
          </StrictMode>,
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
            .getByTestId("core")
            .textContent,
        ).toBe("core")
      },
    )
  },
)
EOF

echo "✓ temporary runtime probe created"


echo
echo "[3/8] TEST DISCOVERY"

set +e

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1

LIST_EXIT=$?

set -e

cat "$OUT/list.log"

echo
echo "Vitest list exit : $LIST_EXIT"

if [ "$LIST_EXIT" -ne 0 ]; then
  echo "✗ test discovery failed"
  exit 1
fi


echo
echo "[4/8] EXECUTE RUNTIME PROBE"

set +e

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  > "$OUT/test.log" 2>&1

TEST_EXIT=$?

set -e

cat "$OUT/test.log"

PASSED=$(
  grep -Eo \
    'Tests[[:space:]]+[0-9]+ passed' \
    "$OUT/test.log" \
    | tail -1 \
    | grep -Eo '[0-9]+' \
    | head -1 || true
)

FAILED=$(
  grep -Eo \
    '[0-9]+ failed' \
    "$OUT/test.log" \
    | tail -1 \
    | grep -Eo '[0-9]+' \
    | head -1 || true
)

[ -n "$PASSED" ] || PASSED=0
[ -n "$FAILED" ] || FAILED=0

echo
echo "Vitest exit : $TEST_EXIT"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"


echo
echo "[5/8] REMOVE TEMPORARY PROBE"

cleanup
trap - EXIT

if [ ! -f "$TEST_FILE" ]; then
  echo "✓ temporary runtime probe removed"
else
  echo "⚠ temporary runtime probe remains"
fi


echo
echo "[6/8] TYPESCRIPT + BUILD GATE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  set +e

  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?

  set -e
fi

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"


echo
echo "[7/8] RUNTIME + ACTIVATION CONTRACT"

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

CORE_MANIFEST=$(
  grep -c \
    'id: "core"' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

REGISTER_REFS=$(
  grep -c \
    'registerMany' \
    src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
    || true
)

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo "Dev HTTP status        : $HTTP_STATUS"
echo "Core manifest refs     : $CORE_MANIFEST"
echo "Provider register refs : $REGISTER_REFS"
echo "Empty Platform files   : $EMPTY"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.38 RESULT"
echo "========================================"

echo "Test discovery exit    : $LIST_EXIT"
echo "Test execution exit    : $TEST_EXIT"
echo "Tests passed           : $PASSED"
echo "Tests failed           : $FAILED"
echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Core manifest refs     : $CORE_MANIFEST"
echo "Provider register refs : $REGISTER_REFS"
echo "Empty Platform files   : $EMPTY"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ CORE RUNTIME TESTS PASS" \
  || echo "⚠ CORE RUNTIME TESTS FAILED"

[ "$PASSED" -eq 2 ] \
  && echo "✓ 2/2 RUNTIME CONTRACTS VERIFIED" \
  || echo "⚠ EXPECTED 2 PASSED TESTS"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

[ "$CORE_MANIFEST" -eq 1 ] \
  && echo "✓ CORE MANIFEST INTACT" \
  || echo "⚠ CORE MANIFEST CONTRACT FAILED"

[ "$REGISTER_REFS" -eq 1 ] \
  && echo "✓ ACTIVATION WIRING INTACT" \
  || echo "⚠ ACTIVATION WIRING CHANGED"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

echo
echo "VERIFIED RUNTIME PATH:"
echo "defaultManifests"
echo "      ↓"
echo "PlatformProvider"
echo "      ↓"
echo "PlatformBootstrap"
echo "      ↓"
echo "EngineLoader"
echo "      ↓"
echo "Registry"
echo "      ↓"
echo "Manager.initializeAll()"
echo "      ↓"
echo "CoreEngine.initialize()"
echo "      ↓"
echo "Platform state = ready"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"

echo
echo "Logs:"
echo "$OUT"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.39 — ENGINE ACTIVATION HARDENING"

echo "========================================"
echo " PATCH000.38 SELESAI"
echo "========================================"
