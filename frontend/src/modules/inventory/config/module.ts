import type { ModuleDefinition } from "@/shared/module/module.types"

export const inventoryModule: ModuleDefinition = {
  id: "inventory",

  name: "Inventory",

  icon: "Package",

  order: 2,

  enabled: true,

  navigation: {
    path: "/inventory",

    menus: [
      {
        id: "inventory.home",
        title: "Overview",
        path: "/inventory",
        icon: "LayoutDashboard",
        order: 1,
      },

      {
        id: "inventory.products",
        title: "Barang",
        path: "/inventory/products",
        icon: "Package",
        order: 2,

        children: [
          {
            id: "inventory.products.list",
            title: "Daftar Barang",
            path: "/inventory/products",
            icon: "Package",
            order: 1,
          },

          {
            id: "inventory.categories",
            title: "Kategori",
            path: "/inventory/categories",
            icon: "FolderTree",
            order: 2,
          },
        ],
      },

      {
        id: "inventory.warehouses",
        title: "Gudang",
        path: "/inventory/warehouses",
        icon: "Warehouse",
        order: 3,
      },
    ],
  },

  security: {
    permissions: [
      "inventory.view",
      "inventory.create",
      "inventory.update",
      "inventory.delete",
    ],
  },

  workspace: {
    enabled: [
      "retail",
      "warehouse",
      "manufacturing",
    ],
  },

  dashboard: {
    widgets: [
      "stock",
      "low-stock",
    ],
  },
}
