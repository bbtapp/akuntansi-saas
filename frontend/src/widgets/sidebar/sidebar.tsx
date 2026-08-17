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
import { resolveIcon } from "@/shared/lib/icon"
import { isNavigationPathActive } from "@/shared/navigation/route-semantics"

import type { ModuleMenu } from "@/shared/module/menu.types"

const AVAILABLE_ROUTES = new Set([
  "/",
  "/menu",
  "/inventory",
  "/dashboard",
  "/DashboardRoute/DashboardRoute",
])

function normalizeMenuPath(
  path: string,
): string {
  const value = path.trim()

  if (!value || value === "#") {
    return ""
  }

  return value.startsWith("/")
    ? value
    : `/${value}`
}

function canNavigate(
  path: string,
): boolean {
  const normalized =
    normalizeMenuPath(path)

  return normalized !== ""
}

function containsActivePath(
  menu: ModuleMenu,
  pathname: string,
): boolean {
  if (
    menu.path &&
    menu.path !== "#" &&
    pathname === menu.path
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
  collapsed?: boolean
}

function SidebarMenuNode({
  menu,
  pathname,
  depth = 0,
  collapsed = false,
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
    Boolean(
      menu.path &&
      menu.path !== "#" &&
      pathname === menu.path,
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
    const normalizedPath =
      normalizeMenuPath(
        menu.path,
      )

    const navigable =
      canNavigate(
        normalizedPath,
      )

    const content = (
      <>
        {MenuIcon && (
          <MenuIcon
            size={18}
            className="h-[18px] w-[18px] shrink-0"
          />
        )}

        <span className="truncate">
          {menu.title}
        </span>
      </>
    )

    if (!navigable) {
      return (
        <li>
          <div
            title="Route belum tersedia"
            className="flex cursor-default items-center gap-3 rounded-xl px-4 py-3 text-sidebar-foreground/50"
            style={{
              paddingLeft:
                `${16 + depth * 16}px`,
            }}
          >
            {content}
          </div>
        </li>
      )
    }

    return (
      <li>
        <Link
          to={normalizedPath}
          title={
            collapsed
              ? menu.title
              : undefined
          }
          aria-current={
            active
              ? "page"
              : undefined
          }
          className={`flex items-center gap-3 rounded-xl px-4 py-3 transition-all duration-200 ${
            active
              ? "border-l-4 border-sidebar-primary bg-sidebar-primary font-semibold text-sidebar-primary-foreground shadow-md"
              : "text-sidebar-foreground/80 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
          }`}
          style={{
            paddingLeft:
              `${16 + depth * 16}px`,
          }}
        >
          {content}
        </Link>
      </li>
    )
  }

  return (
    <li>
      <button
        type="button"
        title={
          collapsed
            ? menu.title
            : undefined
        }
        aria-expanded={expanded}
        onClick={() =>
          setExpanded(
            (current) => !current,
          )
        }
        className={`flex w-full items-center gap-3 rounded-xl px-4 py-3 text-left transition-all duration-200 ${
          active ||
          descendantActive
            ? "bg-sidebar-accent font-semibold text-sidebar-accent-foreground"
            : "text-sidebar-foreground/80 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
        }`}
        style={{
          paddingLeft:
            collapsed
              ? "16px"
              : `${16 + depth * 16}px`,
        }}
      >
        {MenuIcon && (
          <MenuIcon
            size={18}
            className="h-[18px] w-[18px] shrink-0"
          />
        )}

        {!collapsed && (
          <span className="min-w-0 flex-1 truncate">
            {menu.title}
          </span>
        )}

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
                collapsed={collapsed}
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

  const [
    collapsed,
    setCollapsed,
  ] = useState(() => {
    if (typeof window === "undefined") {
      return false
    }

    return (
      window.localStorage.getItem(
        "erp-sidebar-collapsed",
      ) === "true"
    )
  })

  useEffect(() => {
    const toggle = () => {
      setCollapsed((current) => {
        const next = !current

        window.localStorage.setItem(
          "erp-sidebar-collapsed",
          String(next),
        )

        return next
      })
    }

    window.addEventListener(
      "erp-sidebar-toggle",
      toggle,
    )

    return () => {
      window.removeEventListener(
        "erp-sidebar-toggle",
        toggle,
      )
    }
  }, [])

  return (
    <aside
      className={`flex h-full shrink-0 flex-col border-r border-sidebar-border bg-sidebar text-sidebar-foreground transition-[width] duration-300 ease-in-out ${
        collapsed
          ? "w-[72px]"
          : "w-72"
      }`}
    >
      <div
        className={`border-b border-sidebar-border bg-sidebar py-7 ${
          collapsed
            ? "px-3"
            : "px-6"
        }`}
      >
        <div
          className={`flex items-center ${
            collapsed
              ? "justify-center"
              : "gap-3"
          }`}
        >
          <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-primary text-sm font-bold text-primary-foreground">
            E
          </div>

          {!collapsed && (
            <div className="min-w-0">
              <h1 className="truncate text-2xl font-bold">
                ERP Studio
              </h1>

              <p className="mt-1 truncate text-xs uppercase tracking-[0.2em] text-sidebar-foreground/60">
                Enterprise Platform
              </p>
            </div>
          )}
        </div>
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
                  <div
                    className={`mb-3 flex items-center gap-2 px-3 text-[11px] font-bold uppercase tracking-[0.18em] text-sidebar-foreground/60 ${
                      collapsed
                        ? "justify-center"
                        : ""
                    }`}
                    title={
                      collapsed
                        ? module.title
                        : undefined
                    }
                  >
                    {ModuleIcon && (
                      <ModuleIcon
                        size={14}
                        className="h-[14px] w-[14px] shrink-0"
                      />
                    )}

                    {!collapsed && (
                      <span>
                        {module.title}
                      </span>
                    )}
                  </div>

                  <ul className="space-y-1">
                    {module.menus.map(
                      (menu) => (
                        <SidebarMenuNode
                          key={menu.id}
                          menu={menu}
                          pathname={pathname}
                          collapsed={collapsed}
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

      <div className="border-t border-sidebar-border bg-sidebar px-6 py-5 text-xs text-sidebar-foreground/60">
        © 2026 ERP Studio
      </div>
    </aside>
  )
}
