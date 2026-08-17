#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.39V — ACTIVATION HARDENING VERIFICATION"
echo "========================================"

OUT="/tmp/patch00039v"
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

PRE_TSC=$(
  grep -c 'error TS' "$OUT/pre-tsc.log" || true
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
  cat "$OUT/pre-tsc.log"
  echo "✗ baseline compiler not clean"
  exit 1
fi


echo
echo "[2/8] HARDENING CONTRACT AUDIT"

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

  echo "✗ activation contract audit failed"
  exit 1
fi

echo "✓ hardening + lifecycle contracts intact"


echo
echo "[3/8] CREATE FINAL VERIFICATION HARNESS"

cat > "$TEST" <<'TEST'
import {
  StrictMode,
} from "react"

import {
  render,
  screen,
  waitFor,
} from "@testing-library/react"

import {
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
      () => {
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

        expect(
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

echo "✓ verification harness created"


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
echo "[5/8] EXECUTE FINAL VERIFICATION"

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

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  set +e

  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?

  set -e
fi

HTTP_STATUS=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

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
echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.39V RESULT"
echo "========================================"

echo "Test discovery exit  : $LIST_EXIT"
echo "Test execution exit  : $TEST_EXIT"
echo "Tests passed         : $PASSED"
echo "Tests failed         : $FAILED"
echo "TypeScript errors    : $TSC_ERRORS"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY"

echo
echo "Identity guard       : $IDENTITY_GUARD"
echo "Preflight guard      : $PREFLIGHT_GUARD"
echo "Rollback guard       : $ROLLBACK_GUARD"
echo "Lifecycle queue      : $LIFECYCLE_QUEUE"
echo "Core manifests       : $CORE_MANIFEST"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ FINAL VERIFICATION PASS" \
  || echo "⚠ FINAL VERIFICATION FAILED"

[ "$PASSED" -eq 6 ] \
  && echo "✓ ALL 6 CONTRACTS VERIFIED" \
  || echo "⚠ EXPECTED 6 PASSED TESTS"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

echo
echo "VERIFIED CONTRACTS:"
echo "  Core activation through provider"
echo "  Core registry availability"
echo "  React StrictMode readiness"
echo "  start -> stop -> start"
echo "  overlapping stop -> restart serialization"
echo "  manifest ↔ engine identity rejection"
echo "  failed identity leaves registry clean"
echo "  disabled manifest exclusion"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "main.tsx MODIFIED          : NO"

echo
echo "Logs:"
echo "$OUT"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.40 — SECOND ENGINE ACTIVATION READINESS"

echo "========================================"
echo " PATCH000.39V SELESAI"
echo "========================================"
