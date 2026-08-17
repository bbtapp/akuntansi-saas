#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.38R — STRICTMODE LIFECYCLE SERIALIZATION"
echo "========================================"

OUT="/tmp/patch00038r"
BACKUP=".patch-backups/PATCH000.38R"

RUNTIME="src/shared/platform/runtime/PlatformRuntime.ts"
TEST_DIR="src/shared/platform/__tests__"
TEST="$TEST_DIR/strictmode-lifecycle-repair.test.tsx"

rm -rf "$OUT"
mkdir -p "$OUT" "$BACKUP" "$TEST_DIR"

cleanup() {
  rm -f "$TEST"
}

trap cleanup EXIT


echo
echo "[1/8] BASELINE + BACKUP"

npx tsc -b --pretty false \
  > "$OUT/pre-tsc.log" 2>&1 || true

PRE_TSC=$(
  grep -c 'error TS' "$OUT/pre-tsc.log" || true
)

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$OUT/pre-tsc.log"
  echo "✗ baseline TypeScript not clean"
  exit 1
fi

cp "$RUNTIME" "$BACKUP/PlatformRuntime.ts"

echo "TypeScript errors : $PRE_TSC"
echo "✓ PlatformRuntime backed up"


echo
echo "[2/8] SERIALIZE PLATFORM RUNTIME"

cat > "$RUNTIME" <<'EOF'
import {
  PlatformBootstrap,
} from "../bootstrap"

export class PlatformRuntime {
  readonly bootstrap: PlatformBootstrap

  private started = false

  private lifecycle:
    Promise<void> = Promise.resolve()

  constructor(
    bootstrap: PlatformBootstrap =
      new PlatformBootstrap(),
  ) {
    this.bootstrap = bootstrap
  }

  get isStarted(): boolean {
    return this.started
  }

  start(): Promise<void> {
    const operation =
      this.lifecycle.then(
        async () => {
          if (this.started) {
            return
          }

          await this.bootstrap.initialize()

          this.started = true
        },
      )

    this.lifecycle =
      operation.catch(() => undefined)

    return operation
  }

  stop(): Promise<void> {
    const operation =
      this.lifecycle.then(
        async () => {
          if (!this.started) {
            return
          }

          try {
            await this.bootstrap.dispose()
          } finally {
            this.started = false
          }
        },
      )

    this.lifecycle =
      operation.catch(() => undefined)

    return operation
  }
}
EOF

echo "✓ lifecycle queue installed"


echo
echo "[3/8] VERIFY RUNTIME SOURCE"

cat "$RUNTIME"

echo
grep -nE \
  'lifecycle|start\(\)|stop\(\)|bootstrap\.initialize|bootstrap\.dispose' \
  "$RUNTIME"


echo
echo "[4/8] TYPESCRIPT PRE-TEST"

npx tsc -b --pretty false \
  > "$OUT/post-runtime-tsc.log" 2>&1 || true

RUNTIME_TSC=$(
  grep -c 'error TS' \
    "$OUT/post-runtime-tsc.log" || true
)

echo "TypeScript errors : $RUNTIME_TSC"

if [ "$RUNTIME_TSC" -ne 0 ]; then
  cat "$OUT/post-runtime-tsc.log"
  echo "✗ runtime repair does not compile"
  exit 1
fi


echo
echo "[5/8] CREATE REPAIR TEST HARNESS"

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
  "Platform StrictMode lifecycle repair",
  () => {
    it(
      "activates CoreEngine normally",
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
      },
    )

    it(
      "serializes StrictMode start stop start",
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

        expect(
          screen
            .getByTestId("core-name")
            .textContent,
        ).toBe("Core Engine")
      },
    )
  },
)
TEST

echo "✓ temporary repair tests created"


echo
echo "[6/8] EXECUTE REPAIR TESTS"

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
echo "[7/8] CLEANUP + FULL GATES"

cleanup
trap - EXIT

echo "✓ temporary tests removed"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/tsc.log" || true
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
echo " PATCH000.38R RESULT"
echo "========================================"

echo "Test execution exit  : $TEST_EXIT"
echo "Tests passed         : $PASSED"
echo "Tests failed         : $FAILED"
echo "TypeScript errors    : $TSC_ERRORS"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY"

echo
echo "----------------------------------------"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ RUNTIME TESTS PASS" \
  || echo "⚠ RUNTIME TESTS FAILED"

[ "$PASSED" -eq 2 ] \
  && echo "✓ NORMAL + STRICTMODE PASS" \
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

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

echo
echo "LIFECYCLE CONTRACT:"
echo "start #1"
echo "   ↓"
echo "initialize"
echo "   ↓"
echo "stop #1"
echo "   ↓"
echo "dispose + registry clear"
echo "   ↓"
echo "start #2"
echo "   ↓"
echo "load + initialize"
echo "   ↓"
echo "ready"

echo
echo "MODIFIED:"
echo "  PlatformRuntime.ts"

echo
echo "NOT MODIFIED:"
echo "  PlatformProvider"
echo "  PlatformBootstrap"
echo "  EngineLoader"
echo "  EngineRegistry"
echo "  EngineManager"
echo "  CoreEngine"
echo "  defaultManifests"
echo "  main.tsx"

echo
echo "Backup:"
echo "$BACKUP/PlatformRuntime.ts"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.38V — CORE ACTIVATION FINAL VERIFICATION"

echo "========================================"
echo " PATCH000.38R SELESAI"
echo "========================================"
