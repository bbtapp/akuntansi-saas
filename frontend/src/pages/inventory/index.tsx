import { ProductTable } from "@/features/inventory/product/components/product-table"

export function InventoryPage() {
  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-3xl font-bold">
          Inventory
        </h1>

        <p className="text-muted-foreground">
          Inventory Management
        </p>
      </div>

      <ProductTable />
    </div>
  )
}