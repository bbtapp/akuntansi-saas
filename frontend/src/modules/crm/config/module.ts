import type { ModuleDefinition } from "@/shared/module/module.types"

export const crmModule: ModuleDefinition = {
  id: "crm",
  name: "CRM",
  icon: "Users",
  order: 7,
  enabled: true,

  navigation: {
    path: "/crm",
    menus: [
      {
        id: "crm.home",
        title: "CRM",
        path: "/crm",
        icon: "Users",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "crm.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
