export function InventoryStatus() {
  return (
    <div className="rounded-xl border bg-white p-6 shadow-sm">

      <h3 className="mb-4 text-lg font-semibold">
        Inventory Status
      </h3>

      <div className="space-y-3">

        <div className="flex justify-between">
          <span>In Stock</span>
          <span className="font-semibold">1,245</span>
        </div>

        <div className="flex justify-between">
          <span>Low Stock</span>
          <span className="font-semibold text-yellow-600">
            42
          </span>
        </div>

        <div className="flex justify-between">
          <span>Out of Stock</span>
          <span className="font-semibold text-red-600">
            8
          </span>
        </div>

      </div>

    </div>
  )
}
