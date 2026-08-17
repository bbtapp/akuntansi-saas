import { EngineCatalog } from "../catalog"
import { EngineLoader } from "../loaders"
import { DefaultEngineManager, DefaultEngineRegistry } from "../registry"

import type { EngineManifest } from "../manifests"

export class PlatformBootstrap {

  readonly catalog: EngineCatalog

  readonly registry: DefaultEngineRegistry

  readonly manager: DefaultEngineManager

  readonly loader: EngineLoader

  constructor() {

    this.catalog = new EngineCatalog()

    this.registry = new DefaultEngineRegistry()

    this.manager = new DefaultEngineManager(
      this.registry
    )

    this.loader = new EngineLoader(
      this.registry
    )
  }

  register(
    manifest: EngineManifest
  ): void {

    this.catalog.register(manifest)
  }

  registerMany(
    manifests: EngineManifest[]
  ): void {

    this.catalog.registerMany(manifests)
  }

  async initialize(): Promise<void> {

    this.loader.loadAll(
      this.catalog.getAll()
    )

    await this.manager.initializeAll()
  }

  async dispose(): Promise<void> {

    await this.manager.disposeAll()
  }
}
