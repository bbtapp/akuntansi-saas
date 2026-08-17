import type {
  Engine,
  EngineManager,
  EngineRegistry,
} from "../contracts"

export class DefaultEngineManager
  implements EngineManager {
  private readonly registry: EngineRegistry

  constructor(registry: EngineRegistry) {
    this.registry = registry
  }

  initialize(engine: Engine) {
    return engine.initialize()
  }

  async initializeAll() {
    for (const engine of this.registry.getAll()) {
      await engine.initialize()
    }
  }

  async dispose(id: string) {
    const engine = this.registry.get(id)

    if (engine?.dispose) {
      await engine.dispose()
    }
  }

  async disposeAll() {
    for (const engine of this.registry.getAll()) {
      if (engine.dispose) {
        await engine.dispose()
      }
    }
  }
}
