import type { ModuleDefinition } from "@/shared/module/module.types"

export const purchaseModule: ModuleDefinition = {
  id: "purchase",
  name: "Purchase",
  icon: "ShoppingBag",
  order: 4,
  enabled: true,

  navigation: {
    path: "/purchase",
    menus: [
      {
        id: "purchase.home",
        title: "Purchase",
        path: "/purchase",
        icon: "ShoppingBag",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "purchase.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
