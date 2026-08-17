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
