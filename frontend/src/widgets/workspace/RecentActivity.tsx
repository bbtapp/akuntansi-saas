const activities = [
  "Invoice INV-1001 created",
  "Customer PT ABC added",
  "Purchase Order approved",
  "Inventory updated",
  "Payment received",
]

export function RecentActivity() {
  return (
    <div className="rounded-xl border bg-white p-6 shadow-sm">

      <h3 className="mb-4 text-lg font-semibold">
        Recent Activity
      </h3>

      <div className="space-y-3">

        {activities.map(item => (

          <div
            key={item}
            className="rounded-lg bg-gray-50 p-3 text-sm"
          >
            {item}
          </div>

        ))}

      </div>

    </div>
  )
}
