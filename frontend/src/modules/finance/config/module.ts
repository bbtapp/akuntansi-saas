import type { ModuleDefinition } from "@/shared/module/module.types"

export const financeModule: ModuleDefinition = {
  id: "finance",
  name: "Finance",
  icon: "Wallet",
  order: 6,
  enabled: true,

  navigation: {
    path: "/finance",
    menus: [
      {
        id: "finance.home",
        title: "Finance",
        path: "/finance",
        icon: "Wallet",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "finance.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
