#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.03 — CANONICAL NAVIGATION GRAPH"
echo "========================================"

LOG_DIR="/tmp/patch00103"
rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo
echo "[1/8] BASELINE"

npx tsc --noEmit > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/pre-tsc.log" || true
)

echo "TypeScript errors : $PRE_ERRORS"

if [ "$PRE_TSC" -ne 0 ] || [ "$PRE_ERRORS" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"
  echo "✗ baseline not clean"
  exit 1
fi


echo
echo "[2/8] INSTALL CANONICAL NAVIGATION CONTRACT"

cat > src/shared/navigation/contracts/NavigationItem.ts <<'TS'
import type { ModuleMenu } from "@/shared/module/menu.types"

export interface NavigationItem {
  id: string
  title: string
  path: string
  icon?: string
  order: number
  menus: ModuleMenu[]
}
TS

echo "✓ canonical NavigationItem installed"


echo
echo "[3/8] INSTALL CANONICAL NAVIGATION SERVICE"

cat > src/shared/navigation/navigation.service.ts <<'TS'
import { moduleRegistry } from "@/shared/module/registry/module-registry"

import type { NavigationItem } from "./contracts"

export class NavigationService {
  static getNavigation(): NavigationItem[] {
    return moduleRegistry
      .filter((module) => module.enabled !== false)
      .slice()
      .sort((a, b) => a.order - b.order)
      .map((module) => ({
        id: module.id,
        title: module.name,
        path: module.navigation.path,
        icon: module.icon,
        order: module.order,
        menus: module.navigation.menus
          .slice()
          .sort((a, b) => a.order - b.order),
      }))
  }
}
TS

echo "✓ NavigationService is registry-derived"


echo
echo "[4/8] CONNECT NAVIGATION PROVIDER"

cat > src/shared/navigation/providers/NavigationProvider/NavigationProvider.tsx <<'TS'
import {
  useMemo,
  type ReactNode,
} from "react"

import { NavigationContext } from "../../context"
import { NavigationService } from "../../navigation.service"

interface NavigationProviderProps {
  children: ReactNode
}

export function NavigationProvider({
  children,
}: NavigationProviderProps) {
  const menus = useMemo(
    () => NavigationService.getNavigation(),
    [],
  )

  return (
    <NavigationContext.Provider
      value={{
        menus,
      }}
    >
      {children}
    </NavigationContext.Provider>
  )
}
TS

echo "✓ NavigationProvider consumes canonical service"


echo
echo "[5/8] UPDATE APPSHELL SIDEBAR PROJECTION"

cat > src/shared/layouts/layouts/AppShell/components/Sidebar/SidebarContent.tsx <<'TS'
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
TS

echo "✓ AppShell Sidebar projects canonical graph"


echo
echo "[6/8] TYPESCRIPT"

npx tsc --noEmit > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/tsc.log" || true
)

echo "TypeScript errors : $TS_ERRORS"

if [ "$TSC_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/tsc.log"
fi


echo
echo "[7/8] BUILD"

npm run build > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ]; then
  tail -n 120 "$LOG_DIR/build.log"
fi


echo
echo "[8/8] AUTHORITY AUDIT"

PROVIDER_STATIC=$(
  grep -c \
    'from "../../config"' \
    src/shared/navigation/providers/NavigationProvider/NavigationProvider.tsx \
    || true
)

PROVIDER_SERVICE=$(
  grep -c \
    'NavigationService' \
    src/shared/navigation/providers/NavigationProvider/NavigationProvider.tsx \
    || true
)

REGISTRY_SERVICE=$(
  grep -c \
    'moduleRegistry' \
    src/shared/navigation/navigation.service.ts \
    || true
)

SIDEBAR_NAV=$(
  grep -c \
    'useNavigation' \
    src/shared/layouts/layouts/AppShell/components/Sidebar/SidebarContent.tsx \
    || true
)

SIDEBAR_STORE_CONSUMERS=$(
  grep -R -l \
    'sidebar.store' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l
)

echo "Provider static config refs : $PROVIDER_STATIC"
echo "Provider service refs       : $PROVIDER_SERVICE"
echo "Service registry refs       : $REGISTRY_SERVICE"
echo "Sidebar navigation refs     : $SIDEBAR_NAV"
echo "sidebar.store consumers     : $SIDEBAR_STORE_CONSUMERS"

echo
echo "----------------------------------------"

SUCCESS=1

if [ "$TS_ERRORS" -eq 0 ] &&
   [ "$TSC_EXIT" -eq 0 ]; then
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

if [ "$PROVIDER_STATIC" -eq 0 ]; then
  echo "✓ PROVIDER STATIC MENU AUTHORITY REMOVED"
else
  echo "⚠ PROVIDER STILL USES STATIC MENU"
  SUCCESS=0
fi

if [ "$PROVIDER_SERVICE" -gt 0 ] &&
   [ "$REGISTRY_SERVICE" -gt 0 ]; then
  echo "✓ PROVIDER → SERVICE → REGISTRY AUTHORITY"
else
  echo "⚠ CANONICAL AUTHORITY CHAIN FAILED"
  SUCCESS=0
fi

if [ "$SIDEBAR_NAV" -gt 0 ]; then
  echo "✓ SIDEBAR PROJECTS NAVIGATION CONTEXT"
else
  echo "⚠ SIDEBAR NAVIGATION PROJECTION FAILED"
  SUCCESS=0
fi

if [ "$SIDEBAR_STORE_CONSUMERS" -eq 0 ]; then
  echo "✓ NO SECOND SIDEBAR STATE AUTHORITY"
else
  echo "⚠ sidebar.store HAS CONSUMERS"
  SUCCESS=0
fi


echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH001.03 SUCCESS"
else
  echo "⚠ PATCH001.03 FAILED"
fi

echo
echo "ModuleRegistry"
echo "      │"
echo "      ▼"
echo "NavigationService"
echo "      │"
echo "      ▼"
echo "NavigationProvider"
echo "      │"
echo "      ▼"
echo "SidebarContent"

echo
echo "IMPORTANT:"
echo "Registry currently exposes only registered modules."
echo "Legacy navigation sources are intentionally preserved."
echo "No legacy cleanup is performed in this patch."

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH001.04 — MODULE REGISTRY EXPANSION + DYNAMIC MENU TREE"
echo
echo "========================================"
echo " PATCH001.03 SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
