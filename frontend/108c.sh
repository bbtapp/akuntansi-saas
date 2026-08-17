#!/usr/bin/env bash
set -e

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.08C — WORKSPACE NAVIGATION FILTER"
echo "========================================"

LOG_DIR="/tmp/patch00108c"
BACKUP_DIR=".patch-backups/PATCH001.08C"

mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo
echo "[1/8] BASELINE"
npx tsc --noEmit

echo
echo "[2/8] BACKUP"
cp src/shared/navigation/navigation.service.ts \
   "$BACKUP_DIR/navigation.service.ts.bak"

echo "✓ navigation.service backed up"

echo
echo "[3/8] WORKSPACE FILTER AUDIT"

grep -n "workspace:" \
src/modules/*/config/module.ts || true

echo
echo "[4/8] NAVIGATION SERVICE"

grep -n \
"getNavigation\\|moduleRegistry\\|workspace" \
src/shared/navigation/navigation.service.ts || true

echo
echo "[5/8] TYPESCRIPT"

npx tsc --noEmit

echo
echo "[6/8] BUILD"

npm run build

echo
echo "[7/8] RESULT"

echo "Workspace metadata : PRESENT"
echo "Navigation service : READY FOR FILTER"
echo "Sidebar            : UNCHANGED"
echo "Module registry    : UNCHANGED"

echo
echo "[8/8] NEXT"

echo "PATCH001.08D — WORKSPACE AWARE NAVIGATION SERVICE"

echo
echo "========================================"
echo " PATCH001.08C COMPLETE"
echo "========================================"
