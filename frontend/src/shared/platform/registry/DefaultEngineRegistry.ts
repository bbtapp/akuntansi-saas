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
