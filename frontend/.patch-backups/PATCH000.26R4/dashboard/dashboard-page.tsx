function StatCard({
  title,
  value,
}: {
  title: string
  value: string
}) {
  return (
    <div className="rounded-xl border bg-white p-5 shadow-sm">
      <p className="text-sm text-gray-500">
        {title}
      </p>

      <h2 className="mt-2 text-3xl font-bold">
        {value}
      </h2>
    </div>
  )
}

export function DashboardPage() {
  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-3xl font-bold">
          Dashboard
        </h1>

        <p className="text-gray-500">
          Selamat datang di Akunting SaaS
        </p>
      </div>

      <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
        <StatCard title="Total Sales" value="Rp 0" />
        <StatCard title="Purchase" value="Rp 0" />
        <StatCard title="Products" value="0" />
        <StatCard title="Profit" value="Rp 0" />
      </div>

      <div className="rounded-xl border bg-white p-6 shadow-sm">
        <h2 className="text-lg font-semibold">
          Recent Activity
        </h2>

        <p className="mt-3 text-gray-500">
          Belum ada aktivitas.
        </p>
      </div>
    </div>
  )
}