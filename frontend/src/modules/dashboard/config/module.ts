import type { ModuleDefinition } from "@/shared/module/module.types"

export const dashboardModule: ModuleDefinition = {
  id: "dashboard",

  name: "Dashboard",

  icon: "LayoutDashboard",

  order: 1,

  enabled: true,

  navigation: {
    path: "/dashboard",

    menus: [
      {
        id: "dashboard.home",
        title: "Dashboard",
        path: "/dashboard",
        icon: "LayoutDashboard",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "dashboard.view",
    ],
  },

  workspace: {
    enabled: [
      "all",
    ],
  },

  dashboard: {
    widgets: [
      "summary",
      "activity",
    ],
  },
}