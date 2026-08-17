import { Link, useRouterState } from "@tanstack/react-router"
import { useNavigation } from "@/shared/hooks/use-navigation"
import { icons } from "@/shared/lib/icon"

export function Sidebar() {
  const pathname = useRouterState({
    select: (state) => state.location.pathname,
  })

  const modules = useNavigation()

  return (
    <aside className="flex h-full w-72 flex-col border-r border-slate-800 bg-slate-900 text-white">
      <div className="border-b border-slate-800 bg-slate-950 px-6 py-7">
        <h1 className="text-2xl font-bold">
          ERP Studio
        </h1>

        <p className="mt-1 text-xs uppercase tracking-[0.2em] text-slate-500">
          Enterprise Platform
        </p>
      </div>

      <nav className="flex-1 overflow-y-auto px-3 py-5">
        <ul className="space-y-4">
          {modules.map((module) => {
            const ModuleIcon = module.icon
              ? icons[module.icon as keyof typeof icons]
              : null

            return (
              <li key={module.id}>
                <div className="mb-3 flex items-center gap-2 px-3 text-[11px] font-bold uppercase tracking-[0.18em] text-slate-500">
                  {ModuleIcon && (
                    <ModuleIcon
                      size={14}
                      className="h-[14px] w-[14px] shrink-0"
                    />
                  )}
                  <span>{module.title}</span>
                </div>

                <ul className="space-y-1">
                  {module.menus.map((menu) => {
                    const MenuIcon = menu.icon
                      ? icons[menu.icon as keyof typeof icons]
                      : null

                    const active = pathname === menu.path

                    return (
                      <li key={menu.id}>
                        <Link
                          to={menu.path}
                          className={`flex items-center gap-3 rounded-xl px-4 py-3 transition-all duration-200 ${
                            active
                              ? "border-l-4 border-cyan-400 bg-blue-600 font-semibold text-white shadow-md"
                              : "text-slate-300 hover:bg-slate-800 hover:text-white"
                          }`}
                        >
                          {MenuIcon && (
                            <MenuIcon
                              size={18}
                              className="h-[18px] w-[18px] shrink-0"
                            />
                          )}

                          <span className="truncate">
                            {menu.title}
                          </span>
                        </Link>
                      </li>
                    )
                  })}
                </ul>
              </li>
            )
          })}
        </ul>
      </nav>

      <div className="border-t border-slate-800 bg-slate-950 px-6 py-5 text-xs text-slate-500">
        © 2026 ERP Studio
      </div>
    </aside>
  )
}
