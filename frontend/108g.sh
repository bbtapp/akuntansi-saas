#!/usr/bin/env bash
set -e

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.08G — NAVIGATION PROJECTION CONTRACT"
echo "========================================"

echo
echo "[1/7] NAVIGATION ITEM"

sed -n '1,220p' \
src/shared/navigation/contracts/NavigationItem.ts

echo
echo "[2/7] MODULE DEFINITION"

sed -n '1,220p' \
src/shared/module/module.types.ts

echo
echo "[3/7] NAVIGATION SERVICE"

sed -n '1,260p' \
src/shared/navigation/navigation.service.ts

echo
echo "[4/7] REQUIRED PROJECTION"

cat <<'EOF'

NavigationItem

+ workspace: {
+   enabled: string[]
+ }

NavigationService

ModuleDefinition
      │
      ▼
NavigationItem
      │
      ├── navigation
      ├── menus
      └── workspace.enabled

EOF

echo
echo "[5/7] TYPESCRIPT"

npx tsc --noEmit

echo
echo "[6/7] BUILD"

npm run build

echo
echo "[7/7] RESULT"

echo "Projection contract : READY"
echo "Workspace metadata  : REQUIRED"
echo "NavigationProvider  : FUTURE FILTER"

echo
echo "========================================"
echo " PATCH001.08G COMPLETE"
echo "========================================"

