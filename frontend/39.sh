#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.39 — ENGINE ACTIVATION HARDENING"
echo "========================================"

OUT="/tmp/patch00039"
BACKUP=".patch-backups/PATCH000.39"

LOADER="src/shared/platform/loaders/EngineLoader.ts"
TEST_DIR="src/shared/platform/__tests__"
TEST="$TEST_DIR/engine-activation-hardening.test.ts"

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

cp "$LOADER" "$BACKUP/EngineLoader.ts"

echo "✓ EngineLoader backed up"


echo
echo "[2/8] HARDEN ENGINE LOADER"

cat > "$LOADER" <<'EOF'
import {
  EngineCatalog,
} from "../catalog"

import {
  EngineDependencyGraph,
  EngineDependencyResolver,
} from "../dependency"

import type {
  EngineManifest,
} from "../manifests"

import {
  DefaultEngineRegistry,
} from "../registry"

export class EngineLoader {
  private readonly registry:
    DefaultEngineRegistry

  constructor(
    registry: DefaultEngineRegistry,
  ) {
    this.registry = registry
  }

  loadAll(
    manifests: EngineManifest[],
  ): void {
    const catalog =
      new EngineCatalog()

    catalog.registerMany(manifests)

    const enabled =
      catalog
        .getAll()
        .filter(
          (manifest) =>
            manifest.enabled !== false,
        )

    /*
     * Activation identity invariant:
     *
     * Dependency resolution uses manifest.id,
     * while the runtime registry uses engine.id.
     *
     * They must therefore describe the same
     * engine before registry mutation begins.
     */
    for (const manifest of enabled) {
      if (
        manifest.id !==
        manifest.engine.id
      ) {
        throw new Error(
          `Engine manifest identity mismatch: ${manifest.id} != ${manifest.engine.id}`,
        )
      }
    }

    const enabledIds =
      new Set(
        enabled.map(
          (manifest) => manifest.id,
        ),
      )

    for (const manifest of enabled) {
      for (
        const dependency
        of manifest.dependsOn ?? []
      ) {
        if (!catalog.has(dependency)) {
          throw new Error(
            `Missing engine dependency: ${manifest.id} -> ${dependency}`,
          )
        }

        if (!enabledIds.has(dependency)) {
          throw new Error(
            `Disabled engine dependency: ${manifest.id} -> ${dependency}`,
          )
        }
      }
    }

    const graph =
      new EngineDependencyGraph()

    for (const manifest of enabled) {
      graph.register({
        id: manifest.id,
        dependsOn:
          manifest.dependsOn ?? [],
      })
    }

    const resolver =
      new EngineDependencyResolver(
        graph,
      )

    const order =
      resolver.resolve(
        enabled.map(
          (manifest) => manifest.id,
        ),
      )

    /*
     * Resolve the complete activation set
     * before mutating the registry.
     */
    const engines =
      order.map((id) => {
        const manifest =
          catalog.get(id)

        if (!manifest) {
          throw new Error(
            `Resolved engine manifest not found: ${id}`,
          )
        }

        return manifest.engine
      })

    /*
     * Guard registry conflicts before the
     * first registration so loadAll behaves
     * transactionally for known conflicts.
     */
    for (const engine of engines) {
      if (this.registry.has(engine.id)) {
        throw new Error(
          `Engine already registered: ${engine.id}`,
        )
      }
    }

    const registeredIds: string[] = []

    try {
      for (const engine of engines) {
        this.registry.register(engine)

        registeredIds.push(
          engine.id,
        )
      }
    } catch (error) {
      for (
        const id
        of [...registeredIds].reverse()
      ) {
        this.registry.unregister(id)
      }

      throw error
    }
  }
}
EOF

echo "✓ EngineLoader hardened"


echo
echo "[3/8] CONTRACT VERIFY"

grep -nE \
  'identity mismatch|manifest\.engine\.id|registry\.has|registeredIds|registry\.unregister|Missing engine dependency|Disabled engine dependency' \
  "$LOADER"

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

echo
echo "Identity guard : $IDENTITY_GUARD"
echo "Preflight guard: $PREFLIGHT_GUARD"
echo "Rollback guard : $ROLLBACK_GUARD"


echo
echo "[4/8] TYPESCRIPT PRE-TEST"

npx tsc -b --pretty false \
  > "$OUT/post-tsc.log" 2>&1 || true

POST_TSC=$(
  grep -c 'error TS' "$OUT/post-tsc.log" || true
)

echo "TypeScript errors : $POST_TSC"

if [ "$POST_TSC" -ne 0 ]; then
  cat "$OUT/post-tsc.log"
  echo "✗ hardened loader does not compile"
  exit 1
fi


echo
echo "[5/8] CREATE HARDENING TEST HARNESS"

cat > "$TEST" <<'TEST'
import {
  describe,
  expect,
  it,
} from "vitest"

import type {
  Engine,
} from "@/shared/platform/contracts"

import {
  EngineLoader,
} from "@/shared/platform/loaders"

import type {
  EngineManifest,
} from "@/shared/platform/manifests"

import {
  DefaultEngineRegistry,
} from "@/shared/platform/registry"

function engine(
  id: string,
): Engine {
  return {
    id,
    name: id,

    initialize() {},

    dispose() {},
  }
}

function manifest(
  id: string,
  instance: Engine = engine(id),
  options: {
    enabled?: boolean
    dependsOn?: string[]
  } = {},
): EngineManifest {
  return {
    id,
    name: id,
    version: "1.0.0",
    enabled:
      options.enabled ?? true,
    dependsOn:
      options.dependsOn ?? [],
    engine: instance,
  }
}

describe(
  "Engine activation hardening",
  () => {
    it(
      "rejects manifest and engine identity mismatch",
      () => {
        const registry =
          new DefaultEngineRegistry()

        const loader =
          new EngineLoader(registry)

        expect(() => {
          loader.loadAll([
            manifest(
              "workspace",
              engine("theme"),
            ),
          ])
        }).toThrow(
          "Engine manifest identity mismatch: workspace != theme",
        )

        expect(
          registry.getAll(),
        ).toHaveLength(0)
      },
    )

    it(
      "validates all identities before registry mutation",
      () => {
        const registry =
          new DefaultEngineRegistry()

        const loader =
          new EngineLoader(registry)

        expect(() => {
          loader.loadAll([
            manifest("core"),

            manifest(
              "workspace",
              engine("theme"),
              {
                dependsOn: ["core"],
              },
            ),
          ])
        }).toThrow(
          "Engine manifest identity mismatch",
        )

        expect(
          registry.getAll(),
        ).toHaveLength(0)
      },
    )

    it(
      "preserves registry when preflight finds conflict",
      () => {
        const registry =
          new DefaultEngineRegistry()

        const existing =
          engine("core")

        registry.register(existing)

        const loader =
          new EngineLoader(registry)

        expect(() => {
          loader.loadAll([
            manifest("core"),
            manifest(
              "workspace",
              engine("workspace"),
              {
                dependsOn: ["core"],
              },
            ),
          ])
        }).toThrow(
          "Engine already registered: core",
        )

        expect(
          registry.getAll(),
        ).toEqual([existing])

        expect(
          registry.get("workspace"),
        ).toBeUndefined()
      },
    )

    it(
      "still loads dependencies in resolved order",
      () => {
        const registry =
          new DefaultEngineRegistry()

        const loader =
          new EngineLoader(registry)

        loader.loadAll([
          manifest(
            "workspace",
            engine("workspace"),
            {
              dependsOn: ["core"],
            },
          ),
          manifest("core"),
        ])

        expect(
          registry
            .getAll()
            .map((item) => item.id),
        ).toEqual([
          "core",
          "workspace",
        ])
      },
    )

    it(
      "keeps disabled manifests out of registry",
      () => {
        const registry =
          new DefaultEngineRegistry()

        const loader =
          new EngineLoader(registry)

        loader.loadAll([
          manifest("core"),

          manifest(
            "theme",
            engine("theme"),
            {
              enabled: false,
            },
          ),
        ])

        expect(
          registry.has("core"),
        ).toBe(true)

        expect(
          registry.has("theme"),
        ).toBe(false)
      },
    )

    it(
      "still rejects missing dependencies before mutation",
      () => {
        const registry =
          new DefaultEngineRegistry()

        const loader =
          new EngineLoader(registry)

        expect(() => {
          loader.loadAll([
            manifest(
              "workspace",
              engine("workspace"),
              {
                dependsOn: ["core"],
              },
            ),
          ])
        }).toThrow(
          "Missing engine dependency",
        )

        expect(
          registry.getAll(),
        ).toHaveLength(0)
      },
    )
  },
)
TEST

echo "✓ temporary hardening tests created"


echo
echo "[6/8] EXECUTE TESTS"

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
echo "[7/8] CLEANUP + ENGINEERING GATES"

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
echo " PATCH000.39 RESULT"
echo "========================================"

echo "Test execution exit  : $TEST_EXIT"
echo "Tests passed         : $PASSED"
echo "Tests failed         : $FAILED"
echo "TypeScript errors    : $TSC_ERRORS"
echo "Build exit           : $BUILD_EXIT"
echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY"
echo "Identity guard       : $IDENTITY_GUARD"
echo "Preflight guard      : $PREFLIGHT_GUARD"
echo "Rollback guard       : $ROLLBACK_GUARD"

echo
echo "----------------------------------------"

[ "$TEST_EXIT" -eq 0 ] \
  && echo "✓ HARDENING TESTS PASS" \
  || echo "⚠ HARDENING TESTS FAILED"

[ "$PASSED" -eq 6 ] \
  && echo "✓ ALL 6 ACTIVATION CONTRACTS VERIFIED" \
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
echo "ACTIVATION HARDENING:"
echo "  manifest ↔ engine identity invariant"
echo "  identity validation before mutation"
echo "  dependency validation before mutation"
echo "  registry conflict preflight"
echo "  registration rollback safety"
echo "  disabled manifest exclusion"
echo "  dependency ordering preserved"

echo
echo "MODIFIED:"
echo "  EngineLoader.ts"

echo
echo "NOT MODIFIED:"
echo "  PlatformRuntime"
echo "  PlatformBootstrap"
echo "  EngineCatalog"
echo "  EngineRegistry"
echo "  EngineManager"
echo "  CoreEngine"
echo "  defaultManifests"
echo "  PlatformProvider"
echo "  main.tsx"

echo
echo "Backup:"
echo "$BACKUP/EngineLoader.ts"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.39V — ACTIVATION HARDENING VERIFICATION"

echo "========================================"
echo " PATCH000.39 SELESAI"
echo "========================================"
