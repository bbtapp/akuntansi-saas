#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.39VR — VERIFICATION HARNESS REPAIR"
echo "========================================"

OUT="/tmp/patch00039vr"
TEST_DIR="src/shared/platform/__tests__"
TEST="$TEST_DIR/activation-hardening-verification.test.tsx"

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

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/pre-tsc.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$TSC_ERRORS" -ne 0 ]; then
  cat "$OUT/pre-tsc.log"
  echo "✗ compiler baseline dirty"
  exit 1
fi


echo
echo "[2/8] VERIFY PRODUCTION CONTRACTS UNCHANGED"

LOADER="src/shared/platform/loaders/EngineLoader.ts"
RUNTIME="src/shared/platform/runtime/PlatformRuntime.ts"
MANIFESTS="src/shared/platform/bootstrap/defaultManifests.ts"

IDENTITY_GUARD=$(
  grep -c \
    'Engine manifest identity mismatch' \
    "$LOADER" || true
)

PREFLIGHT_GUARD=$(
  grep -c \
    'this.registry.has' \
    "$LOADER" || true
)

ROLLBACK_GUARD=$(
  grep -c \
    'this.registry.unregister' \
    "$LOADER" || true
)

LIFECYCLE_QUEUE=$(
  grep -c \
    'private lifecycle:' \
    "$RUNTIME" || true
)

CORE_MANIFEST=$(
  grep -c \
    'id: "core"' \
    "$MANIFESTS" || true
)

echo "Identity guard  : $IDENTITY_GUARD"
echo "Preflight guard : $PREFLIGHT_GUARD"
echo "Rollback guard  : $ROLLBACK_GUARD"
echo "Lifecycle queue : $LIFECYCLE_QUEUE"
echo "Core manifests  : $CORE_MANIFEST"

if [ "$IDENTITY_GUARD" -ne 1 ] ||
   [ "$PREFLIGHT_GUARD" -ne 1 ] ||
   [ "$ROLLBACK_GUARD" -ne 1 ] ||
   [ "$LIFECYCLE_QUEUE" -ne 1 ] ||
   [ "$CORE_MANIFEST" -ne 1 ]; then

  echo "✗ production contract changed"
  exit 1
fi

echo "✓ production contracts intact"


echo
echo "[3/8] CREATE REPAIRED HARNESS"

cat > "$TEST" <<'TEST'
/**
 * @vitest-environment jsdom
 */

import {
  StrictMode,
} from "react"

import {
  render,
  screen,
  waitFor,
  cleanup,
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

afterEach(() => {
  cleanup()
})

function Probe() {
  const platform =
    usePlatform()

  const core =
    platform.services.registry.get("core")

  return (
    <div>
      <span data-testid="status">
        {platform.state.status}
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

describe(
  "Activation hardening final verification",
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

    it(
      "supports start stop start after hardening",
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
          bootstrap.registry.has("core"),
        ).toBe(true)

        await runtime.stop()

        expect(
          runtime.isStarted,
        ).toBe(false)

        expect(
          bootstrap.registry.has("core"),
        ).toBe(false)

        await runtime.start()

        expect(
          runtime.isStarted,
        ).toBe(true)

        expect(
          bootstrap.registry.has("core"),
        ).toBe(true)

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
          bootstrap.registry.has("core"),
        ).toBe(true)

        await runtime.stop()
      },
    )

    it(
      "rejects identity mismatch without registry mutation",
      async () => {
        const bootstrap =
          new PlatformBootstrap()

        bootstrap.register({
          id: "workspace",
          name: "Workspace Engine",
          version: "1.0.0",
          enabled: true,
          dependsOn: [],
          engine: {
            id: "theme",
            name: "Theme Engine",

            initialize() {},

            dispose() {},
          },
        })

        await expect(
          bootstrap.initialize(),
        ).rejects.toThrow(
          "Engine manifest identity mismatch",
        )

        expect(
          bootstrap.registry.getAll(),
        ).toHaveLength(0)
      },
    )

    it(
      "keeps disabled manifest excluded",
      async () => {
        const bootstrap =
          new PlatformBootstrap()

        bootstrap.register({
          id: "disabled",
          name: "Disabled Engine",
          version: "1.0.0",
          enabled: false,
          dependsOn: [],
          engine: {
            id: "disabled",
            name: "Disabled Engine",

            initialize() {
              throw new Error(
                "disabled engine must not initialize",
              )
            },
          },
        })

        await bootstrap.initialize()

        expect(
          bootstrap.registry.has(
            "disabled",
          ),
        ).toBe(false)

        await bootstrap.dispose()
      },
    )
  },
)
TEST

echo "✓ jsdom environment declared"
echo "✓ async rejection assertion awaited"
echo "✓ Testing Library cleanup installed"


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
echo "[5/8] EXECUTE REPAIRED VERIFICATION"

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

DOCUMENT_ERRORS=$(
  grep -c \
    'document is not defined' \
    "$OUT/test.log" || true
)

UNAWAITED_WARNINGS=$(
  grep -c \
    'was not awaited' \
    "$OUT/test.log" || true
)

echo
echo "Vitest exit       : $TEST_EXIT"
echo "Passed            : $PASSED"
echo "Failed            : $FAILED"
echo "Document errors   : $DOCUMENT_ERRORS"
echo "Unawaited warnings: $UNAWAITED_WARNINGS"


echo
echo "[6/8] REMOVE TEMPORARY HARNESS"

cleanup
trap - EXIT

echo "✓ temporary harness removed"


echo
echo "[7/8] FINAL ENGINEERING GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

FINAL_TSC=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

BUILD_EXIT=99

if [ "$FINAL_TSC" -eq 0 ]; then
  set +e

  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?

  set -e
fi

FINAL_HTTP=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$FINAL_HTTP" ] ||
  FINAL_HTTP="000"

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo "TypeScript errors    : $FINAL_TSC"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $FINAL_HTTP"
echo "Empty Platform files : $EMPTY"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.39VR RESULT"
echo "========================================"

echo "Test discovery exit  : $LIST_EXIT"
echo "Test execution exit  : $TEST_EXIT"
echo "Tests passed         : $PASSED"
echo "Tests failed         : $FAILED"
echo "Document errors      : $DOCUMENT_ERRORS"
echo "Unawaited warnings   : $UNAWAITED_WARNINGS"
echo "TypeScript errors    : $FINAL_TSC"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $FINAL_HTTP"
echo "Empty Platform files : $EMPTY"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ VERIFICATION TESTS PASS" \
  || echo "⚠ VERIFICATION TESTS FAILED"

[ "$PASSED" -eq 6 ] \
  && echo "✓ ALL 6 CONTRACTS VERIFIED" \
  || echo "⚠ EXPECTED 6 PASSED TESTS"

[ "$DOCUMENT_ERRORS" -eq 0 ] \
  && echo "✓ DOM ENVIRONMENT HEALTHY" \
  || echo "⚠ DOM ENVIRONMENT ERROR"

[ "$UNAWAITED_WARNINGS" -eq 0 ] \
  && echo "✓ ASYNC ASSERTIONS CLEAN" \
  || echo "⚠ UNAWAITED ASSERTION"

[ "$FINAL_TSC" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED"

[ "$FINAL_HTTP" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $FINAL_HTTP"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

echo
echo "REPAIR SCOPE:"
echo "  temporary verification harness only"
echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "EXPECTED:"
echo "  Tests passed       : 6"
echo "  Tests failed       : 0"
echo "  Document errors    : 0"
echo "  Unawaited warnings : 0"
echo "  TypeScript errors  : 0"
echo "  Build exit         : 0"
echo "  Dev HTTP status    : 200"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.40 — SECOND ENGINE ACTIVATION READINESS"

echo "========================================"
echo " PATCH000.39VR SELESAI"
echo "========================================"
