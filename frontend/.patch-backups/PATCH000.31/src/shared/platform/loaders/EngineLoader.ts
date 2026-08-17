import { DefaultEngineRegistry } from "../registry"

import type { EngineManifest } from "../manifests"

import { EngineCatalog } from "../catalog"

import {
  EngineDependencyGraph,
  EngineDependencyResolver,
} from "../dependency"

export class EngineLoader {
  private readonly registry: DefaultEngineRegistry

  constructor(registry: DefaultEngineRegistry) {
    this.registry = registry
  }

  loadAll(
    manifests: EngineManifest[],
  ): void {
    const catalog =
      new EngineCatalog()

    catalog.registerMany(manifests)

    const graph =
      new EngineDependencyGraph()

    for (const manifest of catalog.getAll()) {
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
        catalog
          .getAll()
          .map((manifest) => manifest.id),
      )

    for (const id of order) {
      const manifest =
        catalog.get(id)

      if (!manifest) {
        continue
      }

      if (manifest.enabled === false) {
        continue
      }

      this.registry.register(
        manifest.engine,
      )
    }
  }
}
