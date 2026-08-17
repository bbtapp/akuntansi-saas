import type { ModuleDefinition } from "@/shared/module/module.types"

export const accountingModule: ModuleDefinition = {
  id: "accounting",
  name: "Accounting",
  icon: "Calculator",
  order: 5,
  enabled: true,

  navigation: {
    path: "/accounting",
    menus: [
      {
        id: "accounting.home",
        title: "Accounting",
        path: "/accounting",
        icon: "Calculator",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "accounting.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
