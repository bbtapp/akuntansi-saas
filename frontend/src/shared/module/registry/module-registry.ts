import { dashboardModule } from "@/modules/dashboard/config/module"
import { inventoryModule } from "@/modules/inventory/config/module"
import { salesModule } from "@/modules/sales/config/module"
import { purchaseModule } from "@/modules/purchase/config/module"
import { accountingModule } from "@/modules/accounting/config/module"
import { financeModule } from "@/modules/finance/config/module"
import { crmModule } from "@/modules/crm/config/module"
import { hrmModule } from "@/modules/hrm/config/module"
import { posModule } from "@/modules/pos/config/module"
import { manufacturingModule } from "@/modules/manufacturing/config/module"
import { reportModule } from "@/modules/report/config/module"
import { settingsModule } from "@/modules/settings/config/module"
import { menuModule } from "@/modules/menu/config/module"

export const moduleRegistry = [
  dashboardModule,
  inventoryModule,
  salesModule,
  purchaseModule,
  accountingModule,
  financeModule,
  crmModule,
  hrmModule,
  posModule,
  manufacturingModule,
  reportModule,
  menuModule,
  settingsModule,
]
