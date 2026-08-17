#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.01 — DYNAMIC NAVIGATION + SIDEBAR THEME BASELINE AUDIT"
echo "========================================"

echo
echo "[1/12] TYPESCRIPT BASELINE"

npx tsc --noEmit > /tmp/patch00101-tsc.log 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    /tmp/patch00101-tsc.log \
    || true
)

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"

if [ "$TS_ERRORS" -gt 0 ]; then
  sed -n '1,120p' /tmp/patch00101-tsc.log
fi


echo
echo "[2/12] NAVIGATION / LAYOUT DIRECTORY MAP"

find src \
  -type d \
  \( \
    -iname '*navigation*' -o \
    -iname '*sidebar*' -o \
    -iname '*header*' -o \
    -iname '*layout*' -o \
    -iname '*theme*' -o \
    -iname '*menu*' \
  \) \
  | sort


echo
echo "[3/12] NAVIGATION / SIDEBAR / HEADER FILE MAP"

find src \
  -type f \
  \( \
    -iname '*navigation*' -o \
    -iname '*sidebar*' -o \
    -iname '*header*' -o \
    -iname '*layout*' -o \
    -iname '*theme*' -o \
    -iname '*menu*' \
  \) \
  | sort


echo
echo "[4/12] EXISTING MENU DEFINITIONS"

grep -R -n \
  -E \
  'menuItems|menuConfig|navigationItems|navigationConfig|navItems|sidebarItems|children:[[:space:]]*\[|label:|title:' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | head -n 300 \
  || true


echo
echo "[5/12] SIDEBAR IMPLEMENTATIONS"

SIDEBAR_FILES=$(
  find src \
    -type f \
    \( \
      -iname '*sidebar*.ts' -o \
      -iname '*sidebar*.tsx' \
    \) \
    | sort
)

if [ -z "$SIDEBAR_FILES" ]; then
  echo "No Sidebar files found."
else
  while IFS= read -r file; do
    [ -n "$file" ] || continue

    echo
    echo "----- $file -----"
    sed -n '1,360p' "$file"
  done <<< "$SIDEBAR_FILES"
fi


echo
echo "[6/12] HEADER IMPLEMENTATIONS"

HEADER_FILES=$(
  find src \
    -type f \
    \( \
      -iname '*header*.ts' -o \
      -iname '*header*.tsx' \
    \) \
    | sort
)

if [ -z "$HEADER_FILES" ]; then
  echo "No Header files found."
else
  while IFS= read -r file; do
    [ -n "$file" ] || continue

    echo
    echo "----- $file -----"
    sed -n '1,320p' "$file"
  done <<< "$HEADER_FILES"
fi


echo
echo "[7/12] APP SHELL / LAYOUT IMPLEMENTATIONS"

LAYOUT_FILES=$(
  find src \
    -type f \
    \( \
      -iname '*appshell*.ts' -o \
      -iname '*appshell*.tsx' -o \
      -iname '*layout*.ts' -o \
      -iname '*layout*.tsx' \
    \) \
    | sort
)

if [ -z "$LAYOUT_FILES" ]; then
  echo "No AppShell/Layout files found."
else
  while IFS= read -r file; do
    [ -n "$file" ] || continue

    echo
    echo "----- $file -----"
    sed -n '1,360p' "$file"
  done <<< "$LAYOUT_FILES"
fi


echo
echo "[8/12] THEME ENGINE + THEME STATE SURFACE"

grep -R -n \
  -E \
  'ThemeEngine|ThemeProvider|ThemeContext|ThemeRegistry|ThemeService|themeMode|setTheme|useTheme|darkMode|appearance|colorScheme' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | head -n 350 \
  || true


echo
echo "[9/12] CSS / DESIGN TOKEN SURFACE"

grep -R -n \
  -E \
  -- \
  '--(sidebar|background|foreground|primary|accent|border|muted|card|popover)|sidebar-|data-theme|\.dark|@theme' \
  src \
  --include='*.css' \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | head -n 400 \
  || true


echo
echo "[10/12] ROUTER + ROUTE AUTHORITY"

grep -R -n \
  -E \
  'createRouter|createRoute|createRootRoute|createFileRoute|RouterProvider|routeTree|path:|to=|navigate\(|useNavigate|Link' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | head -n 400 \
  || true


echo
echo "[11/12] STATE / PROVIDER / ENGINE AUTHORITY"

grep -R -n \
  -E \
  'createContext|Provider|createStore|zustand|useStore|useSyncExternalStore|Registry|Service|Engine' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  | grep -E \
    'navigation|menu|sidebar|layout|theme|Header|Sidebar|Theme|Layout' \
  | head -n 400 \
  || true


echo
echo "[12/12] DUPLICATE AUTHORITY AUDIT"

echo
echo "Menu-like arrays:"
grep -R -n \
  -E \
  '(menu|nav|sidebar)[A-Za-z0-9_]*[[:space:]]*=[[:space:]]*\[' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  || true

echo
echo "Sidebar state:"
grep -R -n \
  -E \
  'collapsed|isCollapsed|sidebarOpen|isSidebarOpen|setSidebar|toggleSidebar' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  || true

echo
echo "Theme state:"
grep -R -n \
  -E \
  'useState.*theme|theme.*useState|setTheme|currentTheme|activeTheme' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null \
  || true


echo
echo "========================================"
echo " PATCH001.01 AUDIT RESULT"
echo "========================================"

echo "TypeScript errors : $TS_ERRORS"

echo
echo "Questions to resolve:"
echo "A. Where is current menu authority?"
echo "B. Is navigation duplicated between Sidebar/Header/Router?"
echo "C. Does a Navigation Registry/Service already exist?"
echo "D. Who owns Sidebar collapsed/expanded state?"
echo "E. Who owns layout mode?"
echo "F. Does Theme Engine already own sidebar appearance?"
echo "G. Which CSS tokens already exist for Sidebar?"
echo "H. Can current router consume one navigation definition?"
echo "I. Can Header and Sidebar project the same navigation graph?"
echo "J. What existing source can be preserved?"

echo
echo "----------------------------------------"
echo "NO PRODUCTION SOURCE MODIFIED"
echo "NO WORKSPACE SOURCE MODIFIED"
echo "NO THEME SOURCE MODIFIED"
echo "NO NAVIGATION SOURCE MODIFIED"
echo "----------------------------------------"

echo
echo "NEXT:"
echo "PATCH001.02 — DYNAMIC NAVIGATION AUTHORITY CONTRACT"
echo
echo "========================================"
echo " PATCH001.01 SELESAI"
echo "========================================"
