import {
  BadgeDollarSign,
  BarChart3,
  BookOpen,
  Boxes,
  Calculator,
  ChartColumn,
  Contact,
  Factory,
  FolderTree,
  Home,
  LayoutDashboard,
  Monitor,
  Package,
  Settings,
  ShoppingBag,
  ShoppingCart,
  Users,
  Wallet,
  Warehouse,
  type LucideIcon,
} from "lucide-react"

/**
 * Canonical navigation icon registry.
 *
 * Canonical module definitions use Lucide-style
 * PascalCase identifiers.
 *
 * Legacy aliases remain temporarily available for
 * existing consumers while canonical navigation
 * migrates to one vocabulary.
 */
export const icons = {
  BarChart3,
  Calculator,
  Contact,
  Factory,
  FolderTree,
  LayoutDashboard,
  Monitor,
  Package,
  Settings,
  ShoppingBag,
  ShoppingCart,
  Users,
  Wallet,
  Warehouse,

  // Legacy compatibility aliases.
  home: Home,
  boxes: Boxes,
  "shopping-cart": ShoppingCart,
  "book-open": BookOpen,
  "chart-column": ChartColumn,
  settings: Settings,
  "badge-dollar-sign": BadgeDollarSign,
} satisfies Record<string, LucideIcon>

export type IconKey =
  keyof typeof icons

export function resolveIcon(
  icon?: string,
): LucideIcon | null {
  if (!icon) {
    return null
  }

  return (
    icons[
      icon as IconKey
    ] ?? null
  )
}
