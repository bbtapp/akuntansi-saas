import type { Engine } from "../contracts"

export interface EngineManifest {

  id: string

  name: string

  version: string

  description?: string

  enabled?: boolean

  dependsOn?: string[]

  engine: Engine
}
