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
