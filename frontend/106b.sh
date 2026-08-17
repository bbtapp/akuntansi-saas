#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.06B — RECURSIVE DYNAMIC SIDEBAR RENDERER"
echo "========================================"

LOG_DIR="/tmp/patch00106b"
BACKUP_DIR=".patch-backups/PATCH001.06B"

SIDEBAR="src/widgets/sidebar/sidebar.tsx"
MENU_TYPES="src/shared/module/menu.types.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/pre-tsc.log" || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"
  echo "✗ baseline TypeScript failed"
  exit 1
fi

echo
echo "[2/9] BACKUP"

cp "$SIDEBAR" \
  "$BACKUP_DIR/sidebar.tsx"

echo "✓ active Sidebar backed up"

echo
echo "[3/9] INSTALL RECURSIVE SIDEBAR"

cat > "$SIDEBAR" <<'TSX'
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
TSX

echo "✓ recursive Sidebar renderer installed"

echo
echo "[4/9] RECURSION AUDIT"

NODE_REFS=$(
  grep -c \
    'SidebarMenuNode' \
    "$SIDEBAR" \
    || true
)

CHILDREN_REFS=$(
  grep -c \
    'menu.children' \
    "$SIDEBAR" \
    || true
)

ACTIVE_TREE_REFS=$(
  grep -c \
    'containsActivePath' \
    "$SIDEBAR" \
    || true
)

ARIA_EXPANDED_REFS=$(
  grep -c \
    'aria-expanded' \
    "$SIDEBAR" \
    || true
)

echo "SidebarMenuNode refs : $NODE_REFS"
echo "menu.children refs   : $CHILDREN_REFS"
echo "active tree refs     : $ACTIVE_TREE_REFS"
echo "aria-expanded refs   : $ARIA_EXPANDED_REFS"

echo
echo "[5/9] AUTHORITY AUDIT"

NAV_HOOK_REFS=$(
  grep -c \
    '@/shared/hooks/use-navigation' \
    "$SIDEBAR" \
    || true
)

STATIC_MENU_REFS=$(
  grep -Ec \
    'shared/(config/navigation|navigation/config/menu)' \
    "$SIDEBAR" \
    || true
)

SERVICE_REFS=$(
  grep -c \
    'NavigationService' \
    src/shared/hooks/use-navigation.ts \
    || true
)

echo "Canonical hook refs   : $NAV_HOOK_REFS"
echo "Static menu refs      : $STATIC_MENU_REFS"
echo "Hook service refs     : $SERVICE_REFS"

echo
echo "[6/9] TYPESCRIPT"

npx tsc --noEmit > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/tsc.log" || true
)

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"

if [ "$TSC_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/tsc.log"
fi

echo
echo "[7/9] PRODUCTION BUILD"

npm run build > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/build.log"
fi

echo
echo "[8/9] SOURCE CONTRACT"

grep -n \
  -E \
  'SidebarMenuNode|containsActivePath|aria-expanded|children.map|useNavigation' \
  "$SIDEBAR" \
  | head -n 160 \
  || true

echo
echo "[9/9] RESULT"
echo
echo "----------------------------------------"

SUCCESS=1

if [ "$NODE_REFS" -ge 3 ] &&
   [ "$CHILDREN_REFS" -ge 1 ]; then
  echo "✓ RECURSIVE SIDEBAR RENDERER PRESENT"
else
  echo "⚠ RECURSIVE SIDEBAR RENDERER MISSING"
  SUCCESS=0
fi

if [ "$ACTIVE_TREE_REFS" -ge 2 ]; then
  echo "✓ ACTIVE DESCENDANT DETECTION PRESENT"
else
  echo "⚠ ACTIVE DESCENDANT DETECTION MISSING"
  SUCCESS=0
fi

if [ "$ARIA_EXPANDED_REFS" -ge 1 ]; then
  echo "✓ EXPANDABLE PARENT CONTRACT PRESENT"
else
  echo "⚠ EXPANDABLE PARENT CONTRACT MISSING"
  SUCCESS=0
fi

if [ "$NAV_HOOK_REFS" -eq 1 ] &&
   [ "$STATIC_MENU_REFS" -eq 0 ] &&
   [ "$SERVICE_REFS" -ge 1 ]; then
  echo "✓ CANONICAL NAVIGATION AUTHORITY PRESERVED"
else
  echo "⚠ NAVIGATION AUTHORITY DRIFT DETECTED"
  SUCCESS=0
fi

if [ "$TSC_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  SUCCESS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  SUCCESS=0
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH001.06B SUCCESS"
else
  echo "⚠ PATCH001.06B FAILED"
fi

echo
echo "MENU SOURCE        : CANONICAL SERVICE"
echo "MODULE RENDERING   : DYNAMIC"
echo "MENU RENDERING     : RECURSIVE"
echo "NESTING DEPTH      : ARBITRARY"
echo "PARENT STATE       : LOCAL UI STATE"
echo "ACTIVE DESCENDANT  : AUTO EXPAND"
echo "LEAF ACTIVE STATE  : ROUTER PATH"
echo "ICON RESOLUTION    : SAFE FALLBACK"
echo "NAV PROVIDER       : NOT MODIFIED"
echo "MODULE REGISTRY    : NOT MODIFIED"
echo "ROUTER AUTHORITY   : NOT MODIFIED"
echo "THEME AUTHORITY    : NOT MODIFIED"

echo
echo "Modified:"
echo "  $SIDEBAR"

echo
echo "Backup:"
echo "  $BACKUP_DIR"

echo
echo "Logs:"
echo "  $LOG_DIR"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.06C — SIDEBAR ICON REGISTRY NORMALIZATION"
fi

echo
echo "========================================"
echo " PATCH001.06B SELESAI"
echo "========================================"

if [ "$SUCCESS" -ne 1 ]; then
  exit 1
fi
