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
