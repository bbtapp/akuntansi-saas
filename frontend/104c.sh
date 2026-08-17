#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.04C — CANONICAL MODULE DEFINITION EXPANSION"
echo "========================================"

LOG_DIR="/tmp/patch00104c"
BACKUP_DIR=".patch-backups/PATCH001.04C"

REGISTRY="src/shared/module/registry/module-registry.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"

echo
echo "[1/8] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"
  echo "✗ baseline TypeScript failed"
  exit 1
fi

echo
echo "[2/8] BACKUP REGISTRY"

cp "$REGISTRY" \
  "$BACKUP_DIR/module-registry.ts"

echo "✓ registry backed up"

echo
echo "[3/8] INSTALL CANONICAL MODULE DEFINITIONS"

mkdir -p \
  src/modules/sales/config \
  src/modules/purchase/config \
  src/modules/accounting/config \
  src/modules/finance/config \
  src/modules/crm/config \
  src/modules/hrm/config \
  src/modules/pos/config \
  src/modules/manufacturing/config \
  src/modules/report/config \
  src/modules/settings/config

cat > src/modules/sales/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const salesModule: ModuleDefinition = {
  id: "sales",
  name: "Sales",
  icon: "ShoppingCart",
  order: 3,
  enabled: true,

  navigation: {
    path: "/sales",
    menus: [
      {
        id: "sales.home",
        title: "Sales",
        path: "/sales",
        icon: "ShoppingCart",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "sales.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/purchase/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const purchaseModule: ModuleDefinition = {
  id: "purchase",
  name: "Purchase",
  icon: "ShoppingBag",
  order: 4,
  enabled: true,

  navigation: {
    path: "/purchase",
    menus: [
      {
        id: "purchase.home",
        title: "Purchase",
        path: "/purchase",
        icon: "ShoppingBag",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "purchase.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/accounting/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const accountingModule: ModuleDefinition = {
  id: "accounting",
  name: "Accounting",
  icon: "Calculator",
  order: 5,
  enabled: true,

  navigation: {
    path: "/accounting",
    menus: [
      {
        id: "accounting.home",
        title: "Accounting",
        path: "/accounting",
        icon: "Calculator",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "accounting.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/finance/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const financeModule: ModuleDefinition = {
  id: "finance",
  name: "Finance",
  icon: "Wallet",
  order: 6,
  enabled: true,

  navigation: {
    path: "/finance",
    menus: [
      {
        id: "finance.home",
        title: "Finance",
        path: "/finance",
        icon: "Wallet",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "finance.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/crm/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const crmModule: ModuleDefinition = {
  id: "crm",
  name: "CRM",
  icon: "Users",
  order: 7,
  enabled: true,

  navigation: {
    path: "/crm",
    menus: [
      {
        id: "crm.home",
        title: "CRM",
        path: "/crm",
        icon: "Users",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "crm.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/hrm/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const hrmModule: ModuleDefinition = {
  id: "hrm",
  name: "HRM",
  icon: "Contact",
  order: 8,
  enabled: true,

  navigation: {
    path: "/hrm",
    menus: [
      {
        id: "hrm.home",
        title: "HRM",
        path: "/hrm",
        icon: "Contact",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "hrm.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/pos/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const posModule: ModuleDefinition = {
  id: "pos",
  name: "POS",
  icon: "Monitor",
  order: 9,
  enabled: true,

  navigation: {
    path: "/pos",
    menus: [
      {
        id: "pos.home",
        title: "POS",
        path: "/pos",
        icon: "Monitor",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "pos.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/manufacturing/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const manufacturingModule: ModuleDefinition = {
  id: "manufacturing",
  name: "Manufacturing",
  icon: "Factory",
  order: 10,
  enabled: true,

  navigation: {
    path: "/manufacturing",
    menus: [
      {
        id: "manufacturing.home",
        title: "Manufacturing",
        path: "/manufacturing",
        icon: "Factory",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "manufacturing.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/report/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const reportModule: ModuleDefinition = {
  id: "report",
  name: "Report",
  icon: "BarChart3",
  order: 11,
  enabled: true,

  navigation: {
    path: "/report",
    menus: [
      {
        id: "report.home",
        title: "Report",
        path: "/report",
        icon: "BarChart3",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "report.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

cat > src/modules/settings/config/module.ts <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const settingsModule: ModuleDefinition = {
  id: "settings",
  name: "Settings",
  icon: "Settings",
  order: 12,
  enabled: true,

  navigation: {
    path: "/settings",
    menus: [
      {
        id: "settings.home",
        title: "Settings",
        path: "/settings",
        icon: "Settings",
        order: 1,
      },
    ],
  },

  security: {
    permissions: [
      "settings.view",
    ],
  },

  workspace: {
    enabled: ["all"],
  },

  dashboard: {
    widgets: [],
  },
}
TS

echo "✓ 10 canonical definitions installed"

echo
echo "[4/8] EXPAND MODULE REGISTRY"

cat > "$REGISTRY" <<'TS'
import { dashboardModule } from "@/modules/dashboard/config/module"
import { inventoryModule } from "@/modules/inventory/config/module"
import { salesModule } from "@/modules/sales/config/module"
import { purchaseModule } from "@/modules/purchase/config/module"
import { accountingModule } from "@/modules/accounting/config/module"
import { financeModule } from "@/modules/finance/config/module"
import { crmModule } from "@/modules/crm/config/module"
import { hrmModule } from "@/modules/hrm/config/module"
import { posModule } from "@/modules/pos/config/module"
import { manufacturingModule } from "@/modules/manufacturing/config/module"
import { reportModule } from "@/modules/report/config/module"
import { settingsModule } from "@/modules/settings/config/module"

export const moduleRegistry = [
  dashboardModule,
  inventoryModule,
  salesModule,
  purchaseModule,
  accountingModule,
  financeModule,
  crmModule,
  hrmModule,
  posModule,
  manufacturingModule,
  reportModule,
  settingsModule,
]
TS

echo "✓ moduleRegistry expanded"

echo
echo "[5/8] REGISTRY CONTRACT AUDIT"

REGISTRY_COUNT=$(
  grep -c 'Module,$' \
    "$REGISTRY" \
    || true
)

CRM_CANONICAL=$(
  grep -R -c \
    'id: "crm"' \
    src/modules/crm/config/module.ts \
    || true
)

HRM_CANONICAL=$(
  grep -R -c \
    'id: "hrm"' \
    src/modules/hrm/config/module.ts \
    || true
)

POS_CANONICAL=$(
  grep -R -c \
    'id: "pos"' \
    src/modules/pos/config/module.ts \
    || true
)

echo "Registry module refs : $REGISTRY_COUNT"
echo "Canonical crm refs   : $CRM_CANONICAL"
echo "Canonical hrm refs   : $HRM_CANONICAL"
echo "Canonical pos refs   : $POS_CANONICAL"

echo
echo "[6/8] TYPESCRIPT"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/tsc.log" \
    || true
)

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"

if [ "$TSC_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/tsc.log"
fi

echo
echo "[7/8] PRODUCTION BUILD"

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/build.log"
fi

echo
echo "[8/8] RESULT"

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

if [ "$REGISTRY_COUNT" -eq 12 ]; then
  echo "✓ 12 CANONICAL MODULES REGISTERED"
else
  echo "⚠ EXPECTED 12 CANONICAL MODULES"
  SUCCESS=0
fi

if [ "$CRM_CANONICAL" -eq 1 ] &&
   [ "$HRM_CANONICAL" -eq 1 ] &&
   [ "$POS_CANONICAL" -eq 1 ]; then
  echo "✓ CRM / HRM / POS IDs NORMALIZED"
else
  echo "⚠ CANONICAL ID NORMALIZATION FAILED"
  SUCCESS=0
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH001.04C SUCCESS"
else
  echo "⚠ PATCH001.04C FAILED"
fi

echo
echo "CANONICAL AUTHORITY:"
echo
echo "ModuleDefinition"
echo "      │"
echo "      ▼"
echo "moduleRegistry"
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
echo "Legacy uppercase modules preserved."
echo "Router authority unchanged."
echo "Theme authority unchanged."
echo "Database/auth unchanged."

echo
echo "Backup:"
echo "$BACKUP_DIR"

echo
echo "Logs:"
echo "$LOG_DIR"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.05 — RECURSIVE DYNAMIC MENU PROJECTION"
fi

echo
echo "========================================"
echo " PATCH001.04C SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
