#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.31 — PLATFORM LIFECYCLE HARDENING"
echo "========================================"

BACKUP=".patch-backups/PATCH000.31"
OUT="/tmp/patch00031"

rm -rf "$OUT"
mkdir -p "$BACKUP" "$OUT"

backup() {
  FILE="$1"

  if [ -f "$FILE" ]; then
    DEST="$BACKUP/$FILE"
    mkdir -p "$(dirname "$DEST")"
    cp "$FILE" "$DEST"
    echo "✓ backup $FILE"
  fi
}

echo
echo "[1/9] BACKUP"

for FILE in \
  src/shared/platform/catalog/EngineCatalog.ts \
  src/shared/platform/registry/DefaultEngineRegistry.ts \
  src/shared/platform/registry/DefaultEngineManager.ts \
  src/shared/platform/loaders/EngineLoader.ts \
  src/shared/platform/bootstrap/PlatformBootstrap.ts
do
  backup "$FILE"
done


echo
echo "[2/9] HARDEN ENGINE CATALOG"

cat > src/shared/platform/catalog/EngineCatalog.ts <<'EOF'
import type {
  EngineManifest,
} from "../manifests"

export class EngineCatalog {
  private readonly manifests =
    new Map<string, EngineManifest>()

  register(
    manifest: EngineManifest,
  ): void {
    if (this.manifests.has(manifest.id)) {
      throw new Error(
        `Engine manifest already registered: ${manifest.id}`,
      )
    }

    this.manifests.set(
      manifest.id,
      manifest,
    )
  }

  registerMany(
    manifests: EngineManifest[],
  ): void {
    for (const manifest of manifests) {
      this.register(manifest)
    }
  }

  unregister(id: string): void {
    this.manifests.delete(id)
  }

  get(
    id: string,
  ): EngineManifest | undefined {
    return this.manifests.get(id)
  }

  getAll(): EngineManifest[] {
    return [
      ...this.manifests.values(),
    ]
  }

  has(id: string): boolean {
    return this.manifests.has(id)
  }

  clear(): void {
    this.manifests.clear()
  }
}
EOF

echo "✓ duplicate manifests rejected"


echo
echo "[3/9] HARDEN ENGINE REGISTRY"

cat > src/shared/platform/registry/DefaultEngineRegistry.ts <<'EOF'
import type {
  Engine,
  EngineRegistry,
} from "../contracts"

export class DefaultEngineRegistry
  implements EngineRegistry {
  private readonly engines =
    new Map<string, Engine>()

  register(engine: Engine): void {
    if (this.engines.has(engine.id)) {
      throw new Error(
        `Engine already registered: ${engine.id}`,
      )
    }

    this.engines.set(
      engine.id,
      engine,
    )
  }

  unregister(id: string): void {
    this.engines.delete(id)
  }

  get(id: string): Engine | undefined {
    return this.engines.get(id)
  }

  getAll(): Engine[] {
    return [
      ...this.engines.values(),
    ]
  }

  has(id: string): boolean {
    return this.engines.has(id)
  }

  clear(): void {
    this.engines.clear()
  }
}
EOF

echo "✓ duplicate engines rejected"


echo
echo "[4/9] HARDEN ENGINE LOADER"

cat > src/shared/platform/loaders/EngineLoader.ts <<'EOF'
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

    for (const id of order) {
      const manifest =
        catalog.get(id)

      if (!manifest) {
        throw new Error(
          `Resolved engine manifest not found: ${id}`,
        )
      }

      this.registry.register(
        manifest.engine,
      )
    }
  }
}
EOF

echo "✓ dependency validation added"


echo
echo "[5/9] HARDEN ENGINE MANAGER"

cat > src/shared/platform/registry/DefaultEngineManager.ts <<'EOF'
import type {
  Engine,
  EngineManager,
  EngineRegistry,
} from "../contracts"

export class DefaultEngineManager
  implements EngineManager {
  private readonly registry:
    EngineRegistry

  private readonly initializedIds:
    string[] = []

  constructor(
    registry: EngineRegistry,
  ) {
    this.registry = registry
  }

  initialize(engine: Engine) {
    return engine.initialize()
  }

  async initializeAll(): Promise<void> {
    if (this.initializedIds.length > 0) {
      return
    }

    try {
      for (
        const engine
        of this.registry.getAll()
      ) {
        await this.initialize(engine)

        this.initializedIds.push(
          engine.id,
        )
      }
    } catch (error) {
      await this.rollback()

      throw error
    }
  }

  async dispose(
    id: string,
  ): Promise<void> {
    const engine =
      this.registry.get(id)

    if (engine?.dispose) {
      await engine.dispose()
    }

    const index =
      this.initializedIds
        .lastIndexOf(id)

    if (index >= 0) {
      this.initializedIds.splice(
        index,
        1,
      )
    }
  }

  async disposeAll(): Promise<void> {
    const ids = [
      ...this.initializedIds,
    ].reverse()

    let firstError: unknown = null

    for (const id of ids) {
      const engine =
        this.registry.get(id)

      try {
        if (engine?.dispose) {
          await engine.dispose()
        }
      } catch (error) {
        firstError ??= error
      }
    }

    this.initializedIds.length = 0

    if (firstError) {
      throw firstError
    }
  }

  private async rollback(): Promise<void> {
    const ids = [
      ...this.initializedIds,
    ].reverse()

    for (const id of ids) {
      const engine =
        this.registry.get(id)

      try {
        if (engine?.dispose) {
          await engine.dispose()
        }
      } catch {
        // Preserve original initialization error.
      }
    }

    this.initializedIds.length = 0
  }
}
EOF

echo "✓ initialization tracking added"
echo "✓ rollback added"
echo "✓ reverse disposal added"


echo
echo "[6/9] HARDEN BOOTSTRAP"

cat > src/shared/platform/bootstrap/PlatformBootstrap.ts <<'EOF'
import {
  EngineCatalog,
} from "../catalog"

import {
  EngineLoader,
} from "../loaders"

import type {
  EngineManifest,
} from "../manifests"

import {
  DefaultEngineManager,
  DefaultEngineRegistry,
} from "../registry"

export class PlatformBootstrap {
  readonly catalog:
    EngineCatalog

  readonly registry:
    DefaultEngineRegistry

  readonly manager:
    DefaultEngineManager

  readonly loader:
    EngineLoader

  private initialized = false

  constructor() {
    this.catalog =
      new EngineCatalog()

    this.registry =
      new DefaultEngineRegistry()

    this.manager =
      new DefaultEngineManager(
        this.registry,
      )

    this.loader =
      new EngineLoader(
        this.registry,
      )
  }

  get isInitialized(): boolean {
    return this.initialized
  }

  register(
    manifest: EngineManifest,
  ): void {
    if (this.initialized) {
      throw new Error(
        "Cannot register engine after Platform initialization",
      )
    }

    this.catalog.register(
      manifest,
    )
  }

  registerMany(
    manifests: EngineManifest[],
  ): void {
    if (this.initialized) {
      throw new Error(
        "Cannot register engines after Platform initialization",
      )
    }

    this.catalog.registerMany(
      manifests,
    )
  }

  async initialize(): Promise<void> {
    if (this.initialized) {
      return
    }

    this.loader.loadAll(
      this.catalog.getAll(),
    )

    try {
      await this.manager.initializeAll()

      this.initialized = true
    } catch (error) {
      this.registry.clear()

      throw error
    }
  }

  async dispose(): Promise<void> {
    if (!this.initialized) {
      return
    }

    try {
      await this.manager.disposeAll()
    } finally {
      this.registry.clear()
      this.initialized = false
    }
  }
}
EOF

echo "✓ Bootstrap lifecycle guarded"


echo
echo "[7/9] CONTRACT AUDIT"

grep -RniE \
  'already registered|Missing engine dependency|Disabled engine dependency|initializedIds|rollback|reverse|isInitialized|Cannot register' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  | tee "$OUT/contracts.txt" || true

echo
echo "--- root integration check ---"

MAIN_REFS=$(
  grep -cE \
    'PlatformProvider|PlatformRuntime|PlatformBootstrap|usePlatform' \
    src/main.tsx || true
)

echo "main.tsx Platform refs : $MAIN_REFS"


echo
echo "[8/9] TYPESCRIPT + BUILD"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
  "$OUT/tsc.log" || true
)

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?
fi

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"


echo
echo "[9/9] BASELINE GATE"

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

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo
echo "========================================"
echo " PATCH000.31 RESULT"
echo "========================================"

echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Empty Platform files   : $EMPTY"
echo "main.tsx Platform refs : $MAIN_REFS"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED/SKIPPED"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME PRESERVED" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

[ "$MAIN_REFS" -eq 0 ] \
  && echo "✓ PLATFORM STILL ISOLATED" \
  || echo "⚠ PLATFORM ROOT REFERENCE DETECTED"

echo
echo "LIFECYCLE HARDENING:"
echo "✓ duplicate manifest guard"
echo "✓ duplicate engine guard"
echo "✓ missing dependency guard"
echo "✓ disabled dependency guard"
echo "✓ circular dependency resolver preserved"
echo "✓ initialization order tracked"
echo "✓ initialization rollback"
echo "✓ reverse-order disposal"
echo "✓ bootstrap lifecycle guard"

echo
echo "NOT MODIFIED:"
echo "  main.tsx"
echo "  defaultManifests.ts"
echo "  Theme Engine"
echo "  Visual Contract"

echo
echo "SOURCE MODIFIED   : YES"
echo "PLATFORM MODIFIED : YES"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.32 — PLATFORM LIFECYCLE TEST HARNESS"

echo "========================================"
echo " PATCH000.31 SELESAI"
echo "========================================"
