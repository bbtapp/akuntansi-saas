import type { EngineManager } from "./EngineManager"
import type { EngineRegistry } from "./EngineRegistry"

export interface PlatformServices {
  registry: EngineRegistry
  manager: EngineManager
}
