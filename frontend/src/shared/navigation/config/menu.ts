import type {
  NavigationItem,
} from "../contracts"

/**
 * Legacy static navigation compatibility source.
 *
 * This file is intentionally NOT the canonical
 * navigation authority.
 *
 * Canonical navigation:
 *
 * ModuleRegistry
 *      ↓
 * NavigationService
 *      ↓
 * NavigationProvider
 *
 * Keep this source temporarily for legacy imports
 * until migration cleanup is verified.
 */
export const menus: NavigationItem[] = [
  {
    id: "dashboard",
    title: "Dashboard",
    path: "/dashboard",
    order: 1,
    menus: [],
  },
  {
    id: "sales",
    title: "Sales",
    path: "/sales",
    order: 2,
    menus: [],
  },
  {
    id: "purchase",
    title: "Purchase",
    path: "/purchase",
    order: 3,
    menus: [],
  },
  {
    id: "inventory",
    title: "Inventory",
    path: "/inventory",
    order: 4,
    menus: [],
  },
  {
    id: "finance",
    title: "Finance",
    path: "/finance",
    order: 5,
    menus: [],
  },
  {
    id: "crm",
    title: "CRM",
    path: "/crm",
    order: 6,
    menus: [],
  },
  {
    id: "settings",
    title: "Settings",
    path: "/settings",
    order: 7,
    menus: [],
  },
]
