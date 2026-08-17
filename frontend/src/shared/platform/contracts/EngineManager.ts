import type { Engine } from "./Engine"

export interface EngineManager {

  initialize(engine: Engine): Promise<void> | void

  initializeAll(): Promise<void> | void

  dispose(id: string): Promise<void> | void

  disposeAll(): Promise<void> | void
}
