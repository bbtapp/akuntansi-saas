#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.03R — NAVIGATION LEGACY COMPATIBILITY"
echo "========================================"

LOG_DIR="/tmp/patch00103r"
LEGACY_MENU="src/shared/navigation/config/menu.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo
echo "[1/7] CURRENT STATE"

npx tsc --noEmit > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/pre-tsc.log" || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"


echo
echo "[2/7] LEGACY MENU AUDIT"

if [ ! -f "$LEGACY_MENU" ]; then
  echo "✗ legacy navigation config not found"
  exit 1
fi

sed -n '1,160p' "$LEGACY_MENU"


echo
echo "[3/7] INSTALL LEGACY COMPATIBILITY CONTRACT"

cat > "$LEGACY_MENU" <<'TS'
import type {
  NavigationItem,
} from "../contracts"

/**
 * Legacy static navigation compatibility source.
 *
 * This file is intentionally NOT the canonical
 * navigation authority.
 *
 * Canonical navigation:
 *
 * ModuleRegistry
 *      ↓
 * NavigationService
 *      ↓
 * NavigationProvider
 *
 * Keep this source temporarily for legacy imports
 * until migration cleanup is verified.
 */
export const menus: NavigationItem[] = [
  {
    id: "dashboard",
    title: "Dashboard",
    path: "/dashboard",
    order: 1,
    menus: [],
  },
  {
    id: "sales",
    title: "Sales",
    path: "/sales",
    order: 2,
    menus: [],
  },
  {
    id: "purchase",
    title: "Purchase",
    path: "/purchase",
    order: 3,
    menus: [],
  },
  {
    id: "inventory",
    title: "Inventory",
    path: "/inventory",
    order: 4,
    menus: [],
  },
  {
    id: "finance",
    title: "Finance",
    path: "/finance",
    order: 5,
    menus: [],
  },
  {
    id: "crm",
    title: "CRM",
    path: "/crm",
    order: 6,
    menus: [],
  },
  {
    id: "settings",
    title: "Settings",
    path: "/settings",
    order: 7,
    menus: [],
  },
]
TS

echo "✓ legacy config adapted to canonical contract"


echo
echo "[4/7] TYPESCRIPT"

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
echo "[5/7] PRODUCTION BUILD"

npm run build > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ]; then
  tail -n 160 "$LOG_DIR/build.log"
fi


echo
echo "[6/7] CANONICAL AUTHORITY AUDIT"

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

SERVICE_REGISTRY=$(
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

LEGACY_LABELS=$(
  grep -c \
    'label:' \
    "$LEGACY_MENU" \
    || true
)

echo "Provider static refs  : $PROVIDER_STATIC"
echo "Provider service refs : $PROVIDER_SERVICE"
echo "Service registry refs : $SERVICE_REGISTRY"
echo "Sidebar nav refs      : $SIDEBAR_NAV"
echo "Legacy label refs     : $LEGACY_LABELS"


echo
echo "[7/7] RESULT"
echo
echo "----------------------------------------"

SUCCESS=1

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

if [ "$PROVIDER_STATIC" -eq 0 ]; then
  echo "✓ STATIC CONFIG IS NOT PROVIDER AUTHORITY"
else
  echo "⚠ PROVIDER STILL USES STATIC CONFIG"
  SUCCESS=0
fi

if [ "$PROVIDER_SERVICE" -gt 0 ] &&
   [ "$SERVICE_REGISTRY" -gt 0 ]; then
  echo "✓ CANONICAL AUTHORITY CHAIN PRESERVED"
else
  echo "⚠ CANONICAL AUTHORITY CHAIN BROKEN"
  SUCCESS=0
fi

if [ "$SIDEBAR_NAV" -gt 0 ]; then
  echo "✓ SIDEBAR USES NAVIGATION PROJECTION"
else
  echo "⚠ SIDEBAR PROJECTION MISSING"
  SUCCESS=0
fi

if [ "$LEGACY_LABELS" -eq 0 ]; then
  echo "✓ LEGACY CONFIG MATCHES CANONICAL CONTRACT"
else
  echo "⚠ LEGACY LABEL CONTRACT REMAINS"
  SUCCESS=0
fi


echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH001.03R SUCCESS"
else
  echo "⚠ PATCH001.03R FAILED"
fi

echo
echo "CANONICAL AUTHORITY:"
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
echo "Sidebar"
echo
echo "Legacy config remains compatibility only."
echo "No legacy source deleted."

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH001.04 — MODULE REGISTRY EXPANSION + DYNAMIC MENU TREE"

echo
echo "========================================"
echo " PATCH001.03R SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
