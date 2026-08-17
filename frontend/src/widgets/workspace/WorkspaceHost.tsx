import { DashboardHeader } from "./DashboardHeader"
import { StatCard } from "./StatCard"
import { SalesOverview } from "./SalesOverview"
import { RecentActivity } from "./RecentActivity"
import { InventoryStatus } from "./InventoryStatus"
import { QuickActions } from "./QuickActions"

export function WorkspaceHost() {
  return (
    <main className="flex-1 overflow-auto bg-gradient-to-br from-slate-100 via-slate-50 to-slate-200 p-8">

      
      <section className="mb-8 rounded-2xl border border-slate-200 bg-white p-6 shadow-sm">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold text-slate-900">
              ERP Studio Dashboard
            </h1>
            <p className="mt-1 text-sm text-slate-500">
              Welcome back. Here's an overview of today's business performance.
            </p>
          </div>

          <div className="rounded-xl bg-blue-600 px-4 py-2 text-sm font-medium text-white">
            Live
          </div>
        </div>
      </section>

      
      <section className="mb-8 rounded-2xl border border-slate-200 bg-white p-6 shadow-sm">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold text-slate-900">
              ERP Studio Dashboard
            </h1>
            <p className="mt-1 text-sm text-slate-500">
              Welcome back. Here's an overview of today's business performance.
            </p>
          </div>

          <div className="rounded-xl bg-blue-600 px-4 py-2 text-sm font-medium text-white">
            Live
          </div>
        </div>
      </section>

      <DashboardHeader />



      <div className="mb-10 grid gap-6 md:grid-cols-2 xl:grid-cols-4">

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

      <div className="grid gap-8 xl:grid-cols-3 items-start">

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
