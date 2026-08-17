import type { Engine } from "./Engine"

export interface EngineRegistry {

  register(engine: Engine): void

  unregister(id: string): void

  get(id: string): Engine | undefined

  getAll(): Engine[]

  has(id: string): boolean

  clear(): void
}
