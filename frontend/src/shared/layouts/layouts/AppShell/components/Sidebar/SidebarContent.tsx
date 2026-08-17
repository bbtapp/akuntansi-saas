import { Link } from "@tanstack/react-router"

import { useNavigation } from "@/shared/navigation"

export function SidebarContent() {
  const { menus } = useNavigation()

  return (
    <nav className="flex-1 overflow-y-auto px-2 py-4">
      <ul className="space-y-1">
        {menus.map((module) => (
          <li key={module.id}>
            {module.menus.length === 0 ? (
              <Link
                to={module.path}
                className="flex rounded-lg px-3 py-2 text-sm hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
              >
                {module.title}
              </Link>
            ) : (
              <div className="space-y-1">
                <div className="px-3 py-2 text-xs font-semibold uppercase tracking-wide text-sidebar-foreground/60">
                  {module.title}
                </div>

                <ul className="space-y-1">
                  {module.menus.map((menu) => (
                    <li key={menu.id}>
                      <Link
                        to={menu.path}
                        className="flex rounded-lg px-3 py-2 text-sm hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
                      >
                        {menu.title}
                      </Link>
                    </li>
                  ))}
                </ul>
              </div>
            )}
          </li>
        ))}
      </ul>
    </nav>
  )
}
