import type { ModuleDefinition } from "@/shared/module/module.types"

export const settingsModule: ModuleDefinition = {
  id: "settings",
  name: "Settings",
  icon: "Settings",
  order: 12,
  enabled: true,

  navigation: {
    path: "/settings",
    menus: [
      {
        id: "settings.home",
        title: "Settings",
        path: "/settings",
        icon: "Settings",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "settings.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
