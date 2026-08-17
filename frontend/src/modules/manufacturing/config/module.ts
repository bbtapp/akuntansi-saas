import type { ModuleDefinition } from "@/shared/module/module.types"

export const manufacturingModule: ModuleDefinition = {
  id: "manufacturing",
  name: "Manufacturing",
  icon: "Factory",
  order: 10,
  enabled: true,

  navigation: {
    path: "/manufacturing",
    menus: [
      {
        id: "manufacturing.home",
        title: "Manufacturing",
        path: "/manufacturing",
        icon: "Factory",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "manufacturing.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
