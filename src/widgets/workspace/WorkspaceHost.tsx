import { DashboardHeader } from "./DashboardHeader"
import { StatCard } from "./StatCard"
import { SalesOverview } from "./SalesOverview"
import { RecentActivity } from "./RecentActivity"
import { InventoryStatus } from "./InventoryStatus"
import { QuickActions } from "./QuickActions"

export function WorkspaceHost() {
  return (
    <main className="flex-1 overflow-auto bg-gray-50 p-8">

      <DashboardHeader />

      <div className="mb-8 grid gap-6 md:grid-cols-2 xl:grid-cols-4">

        <StatCard
          title="Revenue"
          value="Rp125M"
        />

        <StatCard
          title="Profit"
          value="Rp45M"
        />

        <StatCard
          title="Orders"
          value="1,284"
        />

        <StatCard
          title="Customers"
          value="326"
        />

      </div>

      <div className="grid gap-6 xl:grid-cols-3">

        <div className="xl:col-span-2">
          <SalesOverview />
        </div>

        <RecentActivity />

        <InventoryStatus />

        <QuickActions />

      </div>

    </main>
  )
}
