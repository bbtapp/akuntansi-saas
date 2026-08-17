import {
  useEffect,
  useState,
} from "react"

import {
  ChevronDown,
  ChevronRight,
} from "lucide-react"

import {
  Link,
  useRouterState,
} from "@tanstack/react-router"

import { useNavigation } from "@/shared/hooks/use-navigation"
import { icons } from "@/shared/lib/icon"

import type { ModuleMenu } from "@/shared/module/menu.types"

type IconComponent =
  (typeof icons)[keyof typeof icons]

function resolveIcon(
  icon?: string,
): IconComponent | null {
  if (!icon) {
    return null
  }

  return (
    icons[
      icon as keyof typeof icons
    ] ?? null
  )
}

function isPathActive(
  pathname: string,
  path: string,
): boolean {
  if (pathname === path) {
    return true
  }

  if (path === "/") {
    return false
  }

  return pathname.startsWith(
    `${path}/`,
  )
}

function containsActivePath(
  menu: ModuleMenu,
  pathname: string,
): boolean {
  if (
    isPathActive(
      pathname,
      menu.path,
    )
  ) {
    return true
  }

  return (
    menu.children?.some(
      (child) =>
        containsActivePath(
          child,
          pathname,
        ),
    ) ?? false
  )
}

interface SidebarMenuNodeProps {
  menu: ModuleMenu
  pathname: string
  depth?: number
}

function SidebarMenuNode({
  menu,
  pathname,
  depth = 0,
}: SidebarMenuNodeProps) {
  const children =
    menu.children ?? []

  const hasChildren =
    children.length > 0

  const descendantActive =
    children.some(
      (child) =>
        containsActivePath(
          child,
          pathname,
        ),
    )

  const active =
    isPathActive(
      pathname,
      menu.path,
    )

  const [expanded, setExpanded] =
    useState(descendantActive)

  useEffect(() => {
    if (descendantActive) {
      setExpanded(true)
    }
  }, [descendantActive])

  const MenuIcon =
    resolveIcon(menu.icon)

  if (!hasChildren) {
    return (
      <li>
        <Link
          to={menu.path}
          aria-current={
            active
              ? "page"
              : undefined
          }
          className={`flex items-center gap-3 rounded-xl px-4 py-3 transition-all duration-200 ${
            active
              ? "border-l-4 border-cyan-400 bg-blue-600 font-semibold text-white shadow-md"
              : "text-slate-300 hover:bg-slate-800 hover:text-white"
          }`}
          style={{
            paddingLeft:
              `${16 + depth * 16}px`,
          }}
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
  }

  return (
    <li>
      <button
        type="button"
        aria-expanded={expanded}
        onClick={() =>
          setExpanded(
            (current) => !current,
          )
        }
        className={`flex w-full items-center gap-3 rounded-xl px-4 py-3 text-left transition-all duration-200 ${
          active ||
          descendantActive
            ? "bg-slate-800 font-semibold text-white"
            : "text-slate-300 hover:bg-slate-800 hover:text-white"
        }`}
        style={{
          paddingLeft:
            `${16 + depth * 16}px`,
        }}
      >
        {MenuIcon && (
          <MenuIcon
            size={18}
            className="h-[18px] w-[18px] shrink-0"
          />
        )}

        <span className="min-w-0 flex-1 truncate">
          {menu.title}
        </span>

        {expanded ? (
          <ChevronDown
            size={16}
            className="shrink-0"
          />
        ) : (
          <ChevronRight
            size={16}
            className="shrink-0"
          />
        )}
      </button>

      {expanded && (
        <ul className="mt-1 space-y-1">
          {children.map(
            (child) => (
              <SidebarMenuNode
                key={child.id}
                menu={child}
                pathname={pathname}
                depth={depth + 1}
              />
            ),
          )}
        </ul>
      )}
    </li>
  )
}

export function Sidebar() {
  const pathname =
    useRouterState({
      select: (state) =>
        state.location.pathname,
    })

  const modules =
    useNavigation()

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
          {modules.map(
            (module) => {
              const ModuleIcon =
                resolveIcon(
                  module.icon,
                )

              return (
                <li key={module.id}>
                  <div className="mb-3 flex items-center gap-2 px-3 text-[11px] font-bold uppercase tracking-[0.18em] text-slate-500">
                    {ModuleIcon && (
                      <ModuleIcon
                        size={14}
                        className="h-[14px] w-[14px] shrink-0"
                      />
                    )}

                    <span>
                      {module.title}
                    </span>
                  </div>

                  <ul className="space-y-1">
                    {module.menus.map(
                      (menu) => (
                        <SidebarMenuNode
                          key={menu.id}
                          menu={menu}
                          pathname={pathname}
                        />
                      ),
                    )}
                  </ul>
                </li>
              )
            },
          )}
        </ul>
      </nav>

      <div className="border-t border-slate-800 bg-slate-950 px-6 py-5 text-xs text-slate-500">
        © 2026 ERP Studio
      </div>
    </aside>
  )
}
