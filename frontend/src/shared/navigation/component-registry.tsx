import type { ComponentType } from "react"

import { SalesPage } from "@/modules/Sales/SalesPage"
import { PurchasePage } from "@/modules/Purchase/PurchasePage"
import { InventoryPage } from "@/modules/Inventory/InventoryPage"
import { CRMPage } from "@/modules/CRM/CRMPage"
import { FinancePage } from "@/modules/Finance/FinancePage"
import { AccountingPage } from "@/modules/Accounting/AccountingPage"
import { HRMPage } from "@/modules/HRM/HRMPage"
import { ManufacturingPage } from "@/modules/Manufacturing/ManufacturingPage"
import { POSPage } from "@/modules/POS/POSPage"
import { ReportPage } from "@/modules/Report/ReportPage"
import { SettingsPage } from "@/modules/Settings/SettingsPage"

export const MENU_COMPONENTS = {
  Sales: SalesPage,
  Purchase: PurchasePage,
  Inventory: InventoryPage,
  CRM: CRMPage,
  Finance: FinancePage,
  Accounting: AccountingPage,
  HRM: HRMPage,
  Manufacturing: ManufacturingPage,
  POS: POSPage,
  Report: ReportPage,
  Settings: SettingsPage,
} satisfies Record<string, ComponentType>

export type MenuComponentName =
  keyof typeof MENU_COMPONENTS

export function resolveMenuComponent(
  component: string | null | undefined,
): ComponentType | null {
  if (!component) {
    return null
  }

  return (
    MENU_COMPONENTS[
      component as MenuComponentName
    ] ?? null
  )
}
