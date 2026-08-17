import type { ModuleMenu } from "./menu.types"

export interface ModuleDefinition {
  id: string

  name: string

  icon: string

  order: number

  enabled?: boolean

  navigation: {
    path: string
    menus: ModuleMenu[]
  }

  security: {
    permissions: string[]
  }

  workspace: {
    enabled: string[]
  }

  dashboard: {
    widgets: string[]
  }
}