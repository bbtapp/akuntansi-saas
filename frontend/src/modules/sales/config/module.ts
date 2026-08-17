import type { ModuleDefinition } from "@/shared/module/module.types"

export const salesModule: ModuleDefinition = {
  id: "sales",
  name: "Sales",
  icon: "ShoppingCart",
  order: 3,
  enabled: true,

  navigation: {
    path: "/sales",
    menus: [
      {
        id: "sales.home",
        title: "Sales",
        path: "/sales",
        icon: "ShoppingCart",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "sales.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
