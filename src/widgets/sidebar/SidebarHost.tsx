const menus = [
  "Dashboard",
  "Inventory",
  "Sales",
  "Purchase",
  "CRM",
  "Accounting",
  "Finance",
  "Human Resource",
  "Warehouse",
  "Manufacturing",
  "Reporting",
  "Settings",
]

export function SidebarHost() {
  return (
    <aside className="w-64 border-r bg-white">
      <nav className="space-y-1 p-4">

        {menus.map(menu => (

          <button
            key={menu}
            className="w-full rounded-lg px-3 py-2 text-left text-sm hover:bg-gray-100"
          >
            {menu}
          </button>

        ))}

      </nav>
    </aside>
  )
}
