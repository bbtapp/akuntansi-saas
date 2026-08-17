#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.02 — DYNAMIC NAVIGATION AUTHORITY CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00102"
rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo
echo "[1/10] BASELINE"

npx tsc --noEmit > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/tsc.log" || true
)

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"


echo
echo "[2/10] NAVIGATION DOMAIN TREE"

find src/shared/navigation \
  -maxdepth 5 \
  -type f \
  | sort


echo
echo "[3/10] NAVIGATION CONTRACTS"

for file in \
  src/shared/navigation/contracts/NavigationItem.ts \
  src/shared/navigation/navigation.types.ts \
  src/shared/module/menu.types.ts \
  src/shared/module/module.types.ts
do
  if [ -f "$file" ]; then
    echo
    echo "----- $file -----"
    cat "$file"
  fi
done


echo
echo "[4/10] NAVIGATION PROVIDER + CONTEXT"

for file in \
  src/shared/navigation/context/NavigationContext.tsx \
  src/shared/navigation/providers/NavigationProvider/NavigationProvider.tsx \
  src/shared/navigation/hooks/useNavigation/useNavigation.ts
do
  if [ -f "$file" ]; then
    echo
    echo "----- $file -----"
    cat "$file"
  fi
done


echo
echo "[5/10] NAVIGATION SERVICES"

for file in \
  src/shared/navigation/navigation.service.ts \
  src/shared/services/navigation.service.ts \
  src/shared/hooks/use-navigation.ts
do
  if [ -f "$file" ]; then
    echo
    echo "----- $file -----"
    cat "$file"
  fi
done


echo
echo "[6/10] MODULE REGISTRY"

find src/shared/module \
  -type f \
  | sort

echo

for file in \
  src/shared/module/registry/module-registry.ts \
  src/shared/module/module.types.ts \
  src/shared/module/menu.types.ts
do
  if [ -f "$file" ]; then
    echo
    echo "----- $file -----"
    cat "$file"
  fi
done


echo
echo "[7/10] MODULE NAVIGATION SOURCES"

find src/modules \
  -type f \
  \( \
    -name 'navigation.ts' -o \
    -name 'module.ts' \
  \) \
  -print \
  | sort \
  | while IFS= read -r file
do
  echo
  echo "----- $file -----"
  sed -n '1,240p' "$file"
done


echo
echo "[8/10] LEGACY / STATIC MENU SOURCES"

for file in \
  src/shared/config/navigation/menu.ts \
  src/shared/navigation/config/menu.ts
do
  if [ -f "$file" ]; then
    echo
    echo "----- $file -----"
    cat "$file"
  fi
done


echo
echo "[9/10] CURRENT SIDEBAR CONSUMERS"

FILES=$(
  find src \
    -type f \
    \( \
      -iname '*sidebar*.tsx' -o \
      -iname '*sidebar*.ts' \
    \) \
    | sort
)

while IFS= read -r file
do
  [ -n "$file" ] || continue

  echo
  echo "----- $file -----"

  grep -n \
    -E \
    'menu|navigation|useNavigation|NavigationService|moduleRegistry|sidebarCollapsed|collapsed|Link|path' \
    "$file" \
    || true

done <<< "$FILES"


echo
echo "[10/10] AUTHORITY COUNTS"

MODULE_REGISTRY_REFS=$(
  grep -R -l \
    'moduleRegistry' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l
)

NAV_SERVICE_DEFS=$(
  grep -R -l \
    'class NavigationService' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l
)

NAV_PROVIDER_REFS=$(
  grep -R -l \
    'NavigationProvider' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l
)

STATIC_MENU_FILES=$(
  find src \
    -type f \
    -path '*navigation*menu*.ts' \
    | wc -l
)

SIDEBAR_STORE_REFS=$(
  grep -R -l \
    'sidebar.store' \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l
)

echo "moduleRegistry files      : $MODULE_REGISTRY_REFS"
echo "NavigationService defs    : $NAV_SERVICE_DEFS"
echo "NavigationProvider files  : $NAV_PROVIDER_REFS"
echo "Static navigation menus   : $STATIC_MENU_FILES"
echo "sidebar.store consumers   : $SIDEBAR_STORE_REFS"


echo
echo "========================================"
echo " PATCH001.02 CONTRACT ANALYSIS"
echo "========================================"

cat <<'MODEL'

TARGET AUTHORITY:

Module Registry
      │
      │ registered modules
      ▼
Navigation Service
      │
      │ canonical navigation graph
      ▼
Navigation Provider
      │
      ├──────────────┐
      ▼              ▼
   Sidebar         Header
      │
      ▼
TanStack Router


LAYOUT AUTHORITY:

LayoutProvider
      │
      ├── sidebarCollapsed
      ├── drawerOpen
      └── viewport
              │
              ▼
           Sidebar


THEME AUTHORITY:

ThemeProvider
      │
      ├── light
      └── dark
           │
           ▼
       CSS tokens
           │
           ▼
        Sidebar


RULES:

1. ModuleRegistry owns module registration.
2. NavigationService derives navigation from registered modules.
3. NavigationProvider exposes navigation to React.
4. Sidebar does not own menu configuration.
5. Header does not own menu configuration.
6. Router remains route authority.
7. LayoutProvider owns collapse/drawer state.
8. ThemeProvider owns appearance.
9. sidebar.store must not become second layout authority.
10. Static menu definitions must not become parallel authority.

MODEL


echo
echo "----------------------------------------"

if [ "$TS_ERRORS" -eq 0 ] &&
   [ "$TSC_EXIT" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT BASELINE FAILED"
fi

if [ "$NAV_SERVICE_DEFS" -gt 1 ]; then
  echo "⚠ MULTIPLE NavigationService DEFINITIONS DETECTED"
else
  echo "✓ NAVIGATION SERVICE DEFINITION COUNT ACCEPTABLE"
fi

if [ "$STATIC_MENU_FILES" -gt 1 ]; then
  echo "⚠ MULTIPLE STATIC NAVIGATION MENU SOURCES DETECTED"
else
  echo "✓ STATIC MENU SOURCE COUNT ACCEPTABLE"
fi

if [ "$SIDEBAR_STORE_REFS" -eq 0 ]; then
  echo "✓ sidebar.store HAS NO CONSUMERS"
else
  echo "⚠ sidebar.store HAS ACTIVE CONSUMERS"
fi


echo
echo "========================================"
echo " PATCH001.02 AUDIT COMPLETE"
echo "========================================"

echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "NAVIGATION SOURCE MODIFIED : NO"
echo "THEME SOURCE MODIFIED      : NO"
echo "LAYOUT SOURCE MODIFIED     : NO"

echo
echo "NEXT:"
echo "PATCH001.03 — CANONICAL NAVIGATION GRAPH IMPLEMENTATION"

echo
echo "========================================"
echo " PATCH001.02 SELESAI"
echo "========================================"
