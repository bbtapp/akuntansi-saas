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
