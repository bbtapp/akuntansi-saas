import type { ModuleDefinition } from "@/shared/module/module.types"

export const hrmModule: ModuleDefinition = {
  id: "hrm",
  name: "HRM",
  icon: "Contact",
  order: 8,
  enabled: true,

  navigation: {
    path: "/hrm",
    menus: [
      {
        id: "hrm.home",
        title: "HRM",
        path: "/hrm",
        icon: "Contact",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "hrm.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
