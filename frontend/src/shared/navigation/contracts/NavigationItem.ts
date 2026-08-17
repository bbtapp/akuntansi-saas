import type { ModuleMenu } from "@/shared/module/menu.types"

export interface NavigationItem {
  id: string
  title: string
  path: string
  icon?: string
  order: number
  menus: ModuleMenu[]
}
