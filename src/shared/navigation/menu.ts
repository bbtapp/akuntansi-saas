export interface MenuItem {
  id: string
  title: string
  icon?: string
  path: string
  children?: MenuItem[]
}

export const menus: MenuItem[] = [
  {
    id: "dashboard",
    title: "Dashboard",
    path: "/"
  },
  {
    id: "inventory",
    title: "Inventory",
    path: "/inventory"
  },
  {
    id: "sales",
    title: "Sales",
    path: "/sales"
  },
  {
    id: "purchase",
    title: "Purchase",
    path: "/purchase"
  },
  {
    id: "finance",
    title: "Finance",
    path: "/finance"
  },
  {
    id: "accounting",
    title: "Accounting",
    path: "/accounting"
  },
  {
    id: "crm",
    title: "CRM",
    path: "/crm"
  }
]
