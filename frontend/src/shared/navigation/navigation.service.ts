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
              (a: ModuleMenu, b: ModuleMenu) =>
                a.order - b.order,
            )
            .map(projectMenu),
      }))
  }
}

export function buildNavigationFromMenus(
  apiMenus: Array<{
    id: string
    title: string
    path: string
    icon: string
    parentId: string | null
    order: number
    enabled: boolean
    component?: string | null
  }>,
): NavigationItem[] {
  const seen = new Set<string>()

  const menus =
    apiMenus
      .filter(
        (menu) =>
          menu.enabled !== false,
      )
      .map((menu) => ({
        ...menu,
        path:
          menu.path.trim() === ""
            ? "#"
            : menu.path.startsWith("/")
              ? menu.path
              : `/${menu.path}`,
      }))
      .filter((menu) => {
        const key =
          `${menu.parentId ?? "root"}::${menu.title.trim().toLowerCase()}::${menu.path}`

        if (seen.has(key)) {
          return false
        }

        seen.add(key)
        return true
      })
      .sort(
        (a, b) =>
          a.order - b.order,
      )

  const byId = new Map(
    menus.map(
      (menu) => [menu.id, menu],
    ),
  )

  const childrenByParent =
    new Map<
      string,
      typeof menus
    >()

  const roots: typeof menus = []

  for (const menu of menus) {
    if (
      menu.parentId &&
      byId.has(menu.parentId)
    ) {
      const children =
        childrenByParent.get(
          menu.parentId,
        ) ?? []

      children.push(menu)

      childrenByParent.set(
        menu.parentId,
        children,
      )
    } else {
      roots.push(menu)
    }
  }

  function toModuleMenu(
    menu: (typeof menus)[number],
  ): ModuleMenu {
    const children =
      childrenByParent.get(menu.id)

    return {
      id: menu.id,
      title: menu.title,
      path: menu.path,
      icon:
        menu.icon || undefined,
      order: menu.order,
      ...(children?.length
        ? {
            children:
              children
                .slice()
                .sort(
                  (a, b) =>
                    a.order - b.order,
                )
                .map(
                  toModuleMenu,
                ),
          }
        : {}),
    }
  }

  return [
    {
      id: "master-menu",
      title: "Master Menu",
      path: "",
      icon: "Menu",
      order: 0,
      menus: roots.map(
        toModuleMenu,
      ),
    },
  ]
}
