import type { ModuleDefinition } from "@/shared/module/module.types"

export const menuModule: ModuleDefinition = {
  id: "menu",

  name: "Master Menu",

  icon: "Menu",

  order: 5,

  enabled: true,

  navigation: {
    path: "/menu",
    menus: [
      {
        id: "menu-list",
        title: "Menu Management",
        path: "/menu",
        icon: "Menu",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "menu.view",
      "menu.create",
      "menu.update",
      "menu.delete",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
