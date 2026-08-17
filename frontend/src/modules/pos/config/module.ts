import type { ModuleDefinition } from "@/shared/module/module.types"

export const posModule: ModuleDefinition = {
  id: "pos",
  name: "POS",
  icon: "Monitor",
  order: 9,
  enabled: true,

  navigation: {
    path: "/pos",
    menus: [
      {
        id: "pos.home",
        title: "POS",
        path: "/pos",
        icon: "Monitor",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "pos.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
