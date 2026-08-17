import { moduleRegistry } from "@/shared/module/registry/module-registry"

import type { ModuleMenu } from "@/shared/module/menu.types"

import type { NavigationItem } from "./contracts"

function projectMenu(
  menu: ModuleMenu,
): ModuleMenu {
  const children =
    menu.children === undefined
      ? undefined
      : menu.children
          .slice()
          .sort((a, b) => a.order - b.order)
          .map(projectMenu)

  return {
    ...menu,
    ...(children === undefined
      ? {}
      : { children }),
  }
}

export class NavigationService {
  static getNavigation(): NavigationItem[] {
    return moduleRegistry
      .filter(
        (module) =>
          module.enabled !== false,
      )
      .slice()
      .sort(
        (a, b) =>
          a.order - b.order,
      )
      .map((module) => ({
        id: module.id,
        title: module.name,
        path: module.navigation.path,
        icon: module.icon,
        order: module.order,

        menus:
          module.navigation.menus
            .slice()
            .sort(
              (a, b) =>
                a.order - b.order,
            )
            .map(projectMenu),
      }))
  }
}
