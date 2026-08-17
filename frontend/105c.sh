#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.05C — CANONICAL NESTED MENU FIXTURE"
echo "========================================"

LOG_DIR="/tmp/patch00105c"
BACKUP_DIR=".patch-backups/PATCH001.05C"

MODULE="src/modules/inventory/config/module.ts"
SERVICE="src/shared/navigation/navigation.service.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo
echo "[1/8] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC=$?

PRE_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"
  exit 1
fi


echo
echo "[2/8] BACKUP"

cp "$MODULE" \
  "$BACKUP_DIR/inventory-module.ts"

echo "✓ inventory module backed up"


echo
echo "[3/8] INSTALL CANONICAL NESTED FIXTURE"

cat > "$MODULE" <<'TS'
import type { ModuleDefinition } from "@/shared/module/module.types"

export const inventoryModule: ModuleDefinition = {
  id: "inventory",

  name: "Inventory",

  icon: "Package",

  order: 2,

  enabled: true,

  navigation: {
    path: "/inventory",

    menus: [
      {
        id: "inventory.home",
        title: "Overview",
        path: "/inventory",
        icon: "LayoutDashboard",
        order: 1,
      },

      {
        id: "inventory.products",
        title: "Barang",
        path: "/inventory/products",
        icon: "Package",
        order: 2,

        children: [
          {
            id: "inventory.products.list",
            title: "Daftar Barang",
            path: "/inventory/products",
            icon: "Package",
            order: 1,
          },

          {
            id: "inventory.categories",
            title: "Kategori",
            path: "/inventory/categories",
            icon: "FolderTree",
            order: 2,
          },
        ],
      },

      {
        id: "inventory.warehouses",
        title: "Gudang",
        path: "/inventory/warehouses",
        icon: "Warehouse",
        order: 3,
      },
    ],
  },

  security: {
    permissions: [
      "inventory.view",
      "inventory.create",
      "inventory.update",
      "inventory.delete",
    ],
  },

  workspace: {
    enabled: [
      "retail",
      "warehouse",
      "manufacturing",
    ],
  },

  dashboard: {
    widgets: [
      "stock",
      "low-stock",
    ],
  },
}
TS

echo "✓ canonical nested Inventory fixture installed"


echo
echo "[4/8] FIXTURE CONTRACT AUDIT"

CHILDREN_REFS=$(
  grep -c \
    'children:' \
    "$MODULE" \
    || true
)

PRODUCT_PARENT_REFS=$(
  grep -c \
    'id: "inventory.products"' \
    "$MODULE" \
    || true
)

PRODUCT_LIST_REFS=$(
  grep -c \
    'id: "inventory.products.list"' \
    "$MODULE" \
    || true
)

CATEGORY_REFS=$(
  grep -c \
    'id: "inventory.categories"' \
    "$MODULE" \
    || true
)

WAREHOUSE_REFS=$(
  grep -c \
    'id: "inventory.warehouses"' \
    "$MODULE" \
    || true
)

PROJECT_MENU_REFS=$(
  grep -c \
    'projectMenu' \
    "$SERVICE" \
    || true
)

echo "children refs        : $CHILDREN_REFS"
echo "product parent refs  : $PRODUCT_PARENT_REFS"
echo "product list refs    : $PRODUCT_LIST_REFS"
echo "category refs        : $CATEGORY_REFS"
echo "warehouse refs       : $WAREHOUSE_REFS"
echo "projectMenu refs     : $PROJECT_MENU_REFS"


echo
echo "[5/8] SHOW CANONICAL GRAPH"

echo
echo "Inventory"
echo "├── Overview"
echo "├── Barang"
echo "│   ├── Daftar Barang"
echo "│   └── Kategori"
echo "└── Gudang"


echo
echo "[6/8] TYPESCRIPT"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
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

if [ "$CHILDREN_REFS" -ge 1 ]; then
  echo "✓ NESTED CHILDREN PRESENT"
else
  echo "⚠ NESTED CHILDREN MISSING"
  SUCCESS=0
fi

if [ "$PRODUCT_PARENT_REFS" -eq 1 ] &&
   [ "$PRODUCT_LIST_REFS" -eq 1 ]; then
  echo "✓ PRODUCT PARENT + CHILD PRESENT"
else
  echo "⚠ PRODUCT GRAPH INVALID"
  SUCCESS=0
fi

if [ "$CATEGORY_REFS" -eq 1 ]; then
  echo "✓ CATEGORY IS SINGLE CANONICAL NODE"
else
  echo "⚠ CATEGORY NODE INVALID"
  SUCCESS=0
fi

if [ "$WAREHOUSE_REFS" -eq 1 ]; then
  echo "✓ WAREHOUSE NODE PRESERVED"
else
  echo "⚠ WAREHOUSE NODE INVALID"
  SUCCESS=0
fi

if [ "$PROJECT_MENU_REFS" -ge 2 ]; then
  echo "✓ RECURSIVE PROJECTOR PRESERVED"
else
  echo "⚠ RECURSIVE PROJECTOR NOT DETECTED"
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
  echo "✓ PATCH001.05C SUCCESS"
else
  echo "⚠ PATCH001.05C FAILED"
fi

echo
echo "CANONICAL GRAPH:"
echo
echo "Inventory"
echo "├── Overview"
echo "├── Barang"
echo "│   ├── Daftar Barang"
echo "│   └── Kategori"
echo "└── Gudang"

echo
echo "AUTHORITY:"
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
echo "SIDEBAR RENDERING : NOT MODIFIED"
echo "ROUTER AUTHORITY  : NOT MODIFIED"
echo "THEME AUTHORITY   : NOT MODIFIED"
echo "AUTH              : NOT MODIFIED"
echo "DATABASE          : NOT MODIFIED"

echo
echo "Modified:"
echo "  $MODULE"

echo
echo "Backup:"
echo "  $BACKUP_DIR"

echo
echo "Logs:"
echo "  $LOG_DIR"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.06A — DYNAMIC SIDEBAR RENDERING AUDIT"
fi

echo
echo "========================================"
echo " PATCH001.05C SELESAI"
echo "========================================"

exit $(( SUCCESS == 1 ? 0 : 1 ))
