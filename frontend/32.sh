#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.32 — PLATFORM LIFECYCLE TEST HARNESS"
echo "========================================"

OUT="/tmp/patch00032"
TEST_DIR="src/shared/platform/__tests__"
TEST_FILE="$TEST_DIR/platform-lifecycle.test.ts"

rm -rf "$OUT"
mkdir -p "$OUT" "$TEST_DIR"

cleanup() {
  rm -f "$TEST_FILE"
  rmdir "$TEST_DIR" 2>/dev/null || true
}

trap cleanup EXIT

echo
echo "[1/8] CREATE TEMPORARY TEST HARNESS"

cat > "$TEST_FILE" <<'EOF'
import {
  describe,
  expect,
  it,
} from "vitest"

import type {
  Engine,
} from "../contracts"

import type {
  EngineManifest,
} from "../manifests"

import {
  PlatformBootstrap,
} from "../bootstrap"

import {
  DefaultEngineRegistry,
} from "../registry"

function createEngine(
  id: string,
  log: string[],
  options?: {
    failInitialize?: boolean
    failDispose?: boolean
  },
): Engine {
  return {
    id,
    name: id.toUpperCase(),

    async initialize() {
      log.push(`${id}:initialize`)

      if (options?.failInitialize) {
        throw new Error(
          `${id} initialization failed`,
        )
      }
    },

    async dispose() {
      log.push(`${id}:dispose`)

      if (options?.failDispose) {
        throw new Error(
          `${id} disposal failed`,
        )
      }
    },
  }
}

function manifest(
  engine: Engine,
  dependsOn: string[] = [],
  enabled = true,
): EngineManifest {
  return {
    id: engine.id,
    name: engine.name,
    version: "1.0.0",
    enabled,
    dependsOn,
    engine,
  }
}

describe(
  "Platform lifecycle",
  () => {
    it(
      "initializes dependencies in order and disposes in reverse order",
      async () => {
        const log: string[] = []

        const a =
          createEngine("a", log)

        const b =
          createEngine("b", log)

        const c =
          createEngine("c", log)

        const platform =
          new PlatformBootstrap()

        /*
         * Register intentionally out of dependency order.
         * Resolver must produce A -> B -> C.
         */
        platform.registerMany([
          manifest(c, ["b"]),
          manifest(a),
          manifest(b, ["a"]),
        ])

        await platform.initialize()

        expect(
          platform.isInitialized,
        ).toBe(true)

        expect(log).toEqual([
          "a:initialize",
          "b:initialize",
          "c:initialize",
        ])

        await platform.dispose()

        expect(log).toEqual([
          "a:initialize",
          "b:initialize",
          "c:initialize",

          "c:dispose",
          "b:dispose",
          "a:dispose",
        ])

        expect(
          platform.isInitialized,
        ).toBe(false)

        expect(
          platform.registry.getAll(),
        ).toEqual([])
      },
    )


    it(
      "rolls back initialized engines when initialization fails",
      async () => {
        const log: string[] = []

        const a =
          createEngine("a", log)

        const b =
          createEngine("b", log)

        const c =
          createEngine(
            "c",
            log,
            {
              failInitialize: true,
            },
          )

        const platform =
          new PlatformBootstrap()

        platform.registerMany([
          manifest(c, ["b"]),
          manifest(b, ["a"]),
          manifest(a),
        ])

        await expect(
          platform.initialize(),
        ).rejects.toThrow(
          "c initialization failed",
        )

        expect(log).toEqual([
          "a:initialize",
          "b:initialize",
          "c:initialize",

          "b:dispose",
          "a:dispose",
        ])

        expect(
          platform.isInitialized,
        ).toBe(false)

        expect(
          platform.registry.getAll(),
        ).toEqual([])
      },
    )


    it(
      "rejects duplicate manifests",
      () => {
        const log: string[] = []

        const platform =
          new PlatformBootstrap()

        platform.register(
          manifest(
            createEngine(
              "duplicate",
              log,
            ),
          ),
        )

        expect(() => {
          platform.register(
            manifest(
              createEngine(
                "duplicate",
                log,
              ),
            ),
          )
        }).toThrow(
          /already registered/i,
        )
      },
    )


    it(
      "rejects duplicate engines",
      () => {
        const log: string[] = []

        const registry =
          new DefaultEngineRegistry()

        registry.register(
          createEngine(
            "duplicate",
            log,
          ),
        )

        expect(() => {
          registry.register(
            createEngine(
              "duplicate",
              log,
            ),
          )
        }).toThrow(
          /already registered/i,
        )
      },
    )


    it(
      "rejects missing dependencies",
      async () => {
        const log: string[] = []

        const platform =
          new PlatformBootstrap()

        platform.register(
          manifest(
            createEngine("a", log),
            ["missing"],
          ),
        )

        await expect(
          platform.initialize(),
        ).rejects.toThrow(
          /missing engine dependency/i,
        )

        expect(
          platform.isInitialized,
        ).toBe(false)
      },
    )


    it(
      "rejects disabled dependencies",
      async () => {
        const log: string[] = []

        const platform =
          new PlatformBootstrap()

        platform.registerMany([
          manifest(
            createEngine("a", log),
            ["b"],
          ),

          manifest(
            createEngine("b", log),
            [],
            false,
          ),
        ])

        await expect(
          platform.initialize(),
        ).rejects.toThrow(
          /disabled engine dependency/i,
        )

        expect(
          platform.isInitialized,
        ).toBe(false)
      },
    )


    it(
      "rejects circular dependencies",
      async () => {
        const log: string[] = []

        const platform =
          new PlatformBootstrap()

        platform.registerMany([
          manifest(
            createEngine("a", log),
            ["b"],
          ),

          manifest(
            createEngine("b", log),
            ["c"],
          ),

          manifest(
            createEngine("c", log),
            ["a"],
          ),
        ])

        await expect(
          platform.initialize(),
        ).rejects.toThrow(
          /circular dependency/i,
        )

        expect(
          platform.isInitialized,
        ).toBe(false)
      },
    )


    it(
      "initialize is idempotent",
      async () => {
        const log: string[] = []

        const platform =
          new PlatformBootstrap()

        platform.register(
          manifest(
            createEngine("a", log),
          ),
        )

        await platform.initialize()
        await platform.initialize()

        expect(log).toEqual([
          "a:initialize",
        ])

        await platform.dispose()
      },
    )


    it(
      "dispose is idempotent",
      async () => {
        const log: string[] = []

        const platform =
          new PlatformBootstrap()

        platform.register(
          manifest(
            createEngine("a", log),
          ),
        )

        await platform.initialize()

        await platform.dispose()
        await platform.dispose()

        expect(log).toEqual([
          "a:initialize",
          "a:dispose",
        ])
      },
    )


    it(
      "continues reverse disposal and surfaces the first disposal error",
      async () => {
        const log: string[] = []

        const a =
          createEngine("a", log)

        const b =
          createEngine(
            "b",
            log,
            {
              failDispose: true,
            },
          )

        const c =
          createEngine("c", log)

        const platform =
          new PlatformBootstrap()

        platform.registerMany([
          manifest(a),
          manifest(b, ["a"]),
          manifest(c, ["b"]),
        ])

        await platform.initialize()

        await expect(
          platform.dispose(),
        ).rejects.toThrow(
          "b disposal failed",
        )

        expect(log).toEqual([
          "a:initialize",
          "b:initialize",
          "c:initialize",

          "c:dispose",
          "b:dispose",
          "a:dispose",
        ])

        expect(
          platform.isInitialized,
        ).toBe(false)

        expect(
          platform.registry.getAll(),
        ).toEqual([])
      },
    )
  },
)
EOF

echo "✓ temporary lifecycle tests created"


echo
echo "[2/8] TEST DISCOVERY"

npx vitest list "$TEST_FILE" \
  2>&1 \
  | tee "$OUT/list.log"

LIST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest list exit : $LIST_EXIT"


echo
echo "[3/8] EXECUTE LIFECYCLE TESTS"

set +e

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  2>&1 \
  | tee "$OUT/vitest.log"

TEST_EXIT=${PIPESTATUS[0]}

set -e

PASSED=$(
  grep -Eo \
    '[0-9]+ passed' \
    "$OUT/vitest.log" \
    | tail -1 \
    | grep -Eo '[0-9]+' \
    || true
)

FAILED=$(
  grep -Eo \
    '[0-9]+ failed' \
    "$OUT/vitest.log" \
    | tail -1 \
    | grep -Eo '[0-9]+' \
    || true
)

[ -n "$PASSED" ] || PASSED=0
[ -n "$FAILED" ] || FAILED=0

echo
echo "Vitest exit : $TEST_EXIT"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"


echo
echo "[4/8] REMOVE TEMPORARY HARNESS"

cleanup
trap - EXIT

if [ ! -e "$TEST_FILE" ]; then
  echo "✓ temporary test removed"
else
  echo "⚠ temporary test remains"
fi


echo
echo "[5/8] TYPESCRIPT GATE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
  "$OUT/tsc.log" || true
)

echo "TypeScript errors : $TSC_ERRORS"


echo
echo "[6/8] PRODUCTION BUILD GATE"

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  set +e

  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?

  set -e
fi

echo "Build exit : $BUILD_EXIT"


echo
echo "[7/8] DEV + ISOLATION GATE"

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

MAIN_REFS=$(
  grep -cE \
    'PlatformProvider|PlatformRuntime|PlatformBootstrap|usePlatform' \
    src/main.tsx || true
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
echo "main.tsx Platform refs : $MAIN_REFS"
echo "Empty Platform files   : $EMPTY"


echo
echo "[8/8] RESULT"

echo
echo "========================================"
echo " PATCH000.32 RESULT"
echo "========================================"

echo "Test discovery exit    : $LIST_EXIT"
echo "Test execution exit    : $TEST_EXIT"
echo "Tests passed           : $PASSED"
echo "Tests failed           : $FAILED"
echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "main.tsx Platform refs : $MAIN_REFS"
echo "Empty Platform files   : $EMPTY"

echo
echo "----------------------------------------"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ LIFECYCLE TESTS PASS" \
  || echo "⚠ LIFECYCLE TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED/SKIPPED"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

[ "$MAIN_REFS" -eq 0 ] \
  && echo "✓ PLATFORM STILL ISOLATED" \
  || echo "⚠ PLATFORM ROOT REFERENCE DETECTED"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

echo
echo "BEHAVIOURAL CONTRACTS:"
echo "  dependency initialization order"
echo "  reverse disposal order"
echo "  initialization rollback"
echo "  duplicate manifest guard"
echo "  duplicate engine guard"
echo "  missing dependency guard"
echo "  disabled dependency guard"
echo "  circular dependency guard"
echo "  initialize idempotency"
echo "  dispose idempotency"
echo "  disposal failure cleanup"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "main.tsx MODIFIED          : NO"
echo "defaultManifests MODIFIED  : NO"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.32 SELESAI"
echo "========================================"
