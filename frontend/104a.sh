#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.04A — LEGACY MODULE METADATA AUDIT"
echo "========================================"

MODULES=(
  Accounting
  CRM
  Finance
  HRM
  Inventory
  Manufacturing
  POS
  Purchase
  Report
  Sales
  Settings
)

echo
echo "[1/7] LEGACY MODULE DIRECTORIES"

for module in "${MODULES[@]}"; do
  echo
  echo "----- $module -----"

  find "src/modules/$module" \
    -maxdepth 2 \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -print 2>/dev/null \
    | sort
done


echo
echo "[2/7] NAVIGATION DEFINITIONS"

for module in "${MODULES[@]}"; do
  file="src/modules/$module/navigation.ts"

  if [ -f "$file" ]; then
    echo
    echo "===== $file ====="
    sed -n '1,260p' "$file"
  fi
done


echo
echo "[3/7] ROUTE DEFINITIONS"

for module in "${MODULES[@]}"; do
  for file in \
    "src/modules/$module/route.ts" \
    "src/modules/$module/routes.ts"
  do
    if [ -f "$file" ]; then
      echo
      echo "===== $file ====="
      sed -n '1,300p' "$file"
    fi
  done
done


echo
echo "[4/7] MODULE DEFINITIONS"

find src/modules \
  -maxdepth 4 \
  -type f \
  \( -name 'module.ts' \
     -o -name '*Module.ts' \
     -o -name '*Module.tsx' \) \
  -print \
  | sort

echo

while IFS= read -r file; do
  echo
  echo "===== $file ====="
  sed -n '1,260p' "$file"
done < <(
  find src/modules \
    -maxdepth 4 \
    -type f \
    \( -name 'module.ts' \
       -o -name '*Module.ts' \
       -o -name '*Module.tsx' \) \
    -print \
    | sort
)


echo
echo "[5/7] CANONICAL MODULE DEFINITIONS"

for file in \
  src/modules/dashboard/config/module.ts \
  src/modules/inventory/config/module.ts
do
  echo
  echo "===== $file ====="
  sed -n '1,300p' "$file"
done


echo
echo "[6/7] ROUTE + PAGE COVERAGE"

for domain in \
  dashboard \
  sales \
  purchase \
  inventory \
  accounting \
  finance \
  crm \
  hrm \
  pos \
  manufacturing \
  report \
  settings
do
  echo
  echo "----- $domain -----"

  grep -R -n \
    -E "\"/$domain|'/$(printf '%s' "$domain")" \
    src \
    --include='*.ts' \
    --include='*.tsx' \
    2>/dev/null \
    | head -n 80 \
    || true
done


echo
echo "[7/7] DUPLICATE DOMAIN AUDIT"

echo
echo "Inventory directories:"
find src/modules \
  -maxdepth 1 \
  -type d \
  -iname 'inventory' \
  -print \
  | sort

echo
echo "Module IDs:"
grep -R -n \
  -E 'id:[[:space:]]*["'\''](dashboard|sales|purchase|inventory|accounting|finance|crm|hrm|pos|manufacturing|report|settings)["'\'']' \
  src/modules \
  --include='*.ts' \
  --include='*.tsx' \
  || true

echo
echo "Navigation paths:"
grep -R -n \
  -E 'path:[[:space:]]*["'\'']/(dashboard|sales|purchase|inventory|accounting|finance|crm|hrm|pos|manufacturing|report|settings)' \
  src/modules \
  --include='*.ts' \
  --include='*.tsx' \
  || true


echo
echo "========================================"
echo " PATCH001.04A AUDIT COMPLETE"
echo " NO FILE MODIFIED"
echo "========================================"
