
import type { MenuItem } from "./menu.types"
export const menus: MenuItem[] = [
  {
    id: "page-manager",
    title: "Page Manager",
    path: "/page-manager",
    icon: "LayoutDashboard",
  },

  {
    id: "dashboard",
    title: "Dashboard",
    icon:"home",
    path: "/dashboard",
  },

  {
    id: "inventory",
    title: "Inventory",
    icon:"boxes",
    children: [
      {
        id: "products",
        title: "Products",
        path: "/inventory/products",
      },

      {
        id: "categories",
        title: "Categories",
        path: "/inventory/categories",
      },

      {
        id: "warehouse",
        title: "Warehouse",
        path: "/inventory/warehouse",
      },
    ],
  },

  {
    id: "sales",
    title: "Sales",
    icon:"badge-dollar-sign",
    path: "/sales",
  },

  {
    id: "purchase",
    title: "Purchase",
    icon:"shopping-cart",
    path: "/purchase",
  },

  {
    id: "accounting",
    title: "Accounting",
    icon:"book-open",
    path: "/accounting",
  },

  {
    id: "report",
    title: "Report",
    icon:"chart-column",
    path: "/report",
  },

  {
    id: "settings",
    title: "Settings",
    icon:"Settings",
    path: "/settings",
  },
]