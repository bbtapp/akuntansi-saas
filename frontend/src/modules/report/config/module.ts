import type { ModuleDefinition } from "@/shared/module/module.types"

export const reportModule: ModuleDefinition = {
  id: "report",
  name: "Report",
  icon: "BarChart3",
  order: 11,
  enabled: true,

  navigation: {
    path: "/report",
    menus: [
      {
        id: "report.home",
        title: "Report",
        path: "/report",
        icon: "BarChart3",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "report.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
