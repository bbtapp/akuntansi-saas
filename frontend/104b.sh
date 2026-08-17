#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.04B — CANONICAL MODULE EXPANSION PLAN"
echo "========================================"

LOG_DIR="/tmp/patch00104b"
REGISTRY="src/shared/module/registry/module-registry.ts"
NAV_SERVICE="src/shared/navigation/navigation.service.ts"
MODULE_TYPES="src/shared/module/module.types.ts"
MENU_TYPES="src/shared/module/menu.types.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo
echo "[1/8] BASELINE"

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


echo
echo "[2/8] CANONICAL CONTRACT"

cat "$MODULE_TYPES"

echo

cat "$MENU_TYPES"


echo
echo "[3/8] CURRENT CANONICAL REGISTRY"

cat "$REGISTRY"


echo
echo "[4/8] CURRENT NAVIGATION SERVICE"

cat "$NAV_SERVICE"


echo
echo "[5/8] TARGET MODULE GRAPH"

cat <<'GRAPH'

Canonical target:

dashboard
inventory
sales
purchase
accounting
finance
crm
hrm
pos
manufacturing
report
settings


Canonical IDs and roots:

dashboard       -> /dashboard
inventory       -> /inventory
sales           -> /sales
purchase        -> /purchase
accounting      -> /accounting
finance         -> /finance
crm             -> /crm
hrm             -> /hrm
pos             -> /pos
manufacturing   -> /manufacturing
report          -> /report
settings        -> /settings


IMPORTANT NORMALIZATION:

legacy cRM  -> crm
legacy /cRM -> /crm

legacy hRM  -> hrm
legacy /hRM -> /hrm

legacy pOS  -> pos
legacy /pOS -> /pos


AUTHORITY:

ModuleDefinition
      │
      ▼
moduleRegistry
      │
      ▼
NavigationService
      │
      ▼
NavigationProvider
      │
      ▼
Sidebar


Legacy module.ts
Legacy navigation.ts
Legacy route.ts
      │
      X
NOT canonical authority

GRAPH


echo
echo "[6/8] LEGACY/CANONICAL COLLISION AUDIT"

echo
echo "Module IDs:"

grep -R -n \
  -E 'id:[[:space:]]*["'\''](cRM|hRM|pOS|crm|hrm|pos|inventory)["'\'']' \
  src/modules \
  --include='*.ts' \
  --include='*.tsx' \
  || true

echo
echo "Paths:"

grep -R -n \
  -E 'path:[[:space:]]*["'\'']/(cRM|hRM|pOS|crm|hrm|pos|inventory)' \
  src/modules \
  --include='*.ts' \
  --include='*.tsx' \
  || true

echo
echo "Inventory definitions:"

find src/modules \
  -maxdepth 3 \
  -type f \
  -ipath '*inventory*' \
  \( -name 'module.ts' \
     -o -name '*Module.ts' \
     -o -name 'navigation.ts' \
     -o -name 'route.ts' \) \
  -print \
  | sort


echo
echo "[7/8] ROUTE REALITY"

for path in \
  dashboard \
  inventory \
  sales \
  purchase \
  accounting \
  finance \
  crm \
  hrm \
  pos \
  manufacturing \
  report \
  settings
do
  count=$(
    grep -R \
      -E \
      "path:[[:space:]]*[\"']/$path|createFileRoute\\([\"']/$path" \
      src \
      --include='*.ts' \
      --include='*.tsx' \
      2>/dev/null \
      | wc -l
  )

  printf "%-15s : %s refs\n" \
    "$path" \
    "$count"
done


echo
echo "[8/8] IMPLEMENTATION BOUNDARY"

cat <<'BOUNDARY'

PATCH001.04 implementation SHOULD:

1. Preserve existing canonical Dashboard.
2. Preserve lowercase canonical Inventory.
3. Add canonical ModuleDefinition for:
   Sales
   Purchase
   Accounting
   Finance
   CRM
   HRM
   POS
   Manufacturing
   Report
   Settings

4. Normalize canonical IDs:
   crm
   hrm
   pos

5. Normalize canonical paths:
   /crm
   /hrm
   /pos

6. Register canonical definitions through
   moduleRegistry only.

7. Keep legacy files temporarily.

8. Do NOT delete uppercase Inventory yet.

9. Do NOT make legacy navigation.ts authority.

10. Do NOT change router authority yet.

11. Do NOT modify database/auth/theme.

12. Keep TypeScript/build clean.


NEXT ARCHITECTURE:

PATCH001.04C
Canonical ModuleDefinition Expansion

PATCH001.05
Recursive Dynamic Menu Projection

PATCH001.06
Dynamic Sidebar Rendering

PATCH001.07
Dynamic Sidebar Theme Contract

BOUNDARY


echo
echo "========================================"
echo " PATCH001.04B COMPLETE"
echo " NO FILE MODIFIED"
echo "========================================"
