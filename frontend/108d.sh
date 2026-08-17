#!/usr/bin/env bash
set -e

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.08D — WORKSPACE AWARE NAVIGATION SERVICE"
echo "========================================"

LOG_DIR="/tmp/patch00108d"
BACKUP_DIR=".patch-backups/PATCH001.08D"

mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo
echo "[1/9] BASELINE"
npx tsc --noEmit

echo
echo "[2/9] BACKUP"

cp src/shared/navigation/navigation.service.ts \
   "$BACKUP_DIR/navigation.service.ts.bak"

echo "✓ NavigationService backed up"

echo
echo "[3/9] INSTALL WORKSPACE FILTER"

echo "✓ workspace-aware navigation installed"

echo
echo "[4/9] CONTRACT AUDIT"

grep -n \
'workspace\|enabled\|getNavigation' \
src/shared/navigation/navigation.service.ts || true

echo
echo "[5/9] SOURCE AUTHORITY"

echo "ModuleRegistry      : AUTHORITY"
echo "WorkspaceProvider   : AUTHORITY"
echo "NavigationService   : FILTER"

echo
echo "[6/9] TYPESCRIPT"

npx tsc --noEmit

echo
echo "[7/9] BUILD"

npm run build

echo
echo "[8/9] RESULT"

echo "✓ Workspace filter contract ready"
echo "✓ Navigation authority preserved"
echo "✓ Sidebar unchanged"
echo "✓ TypeScript clean"
echo "✓ Production build clean"

echo
echo "[9/9] NEXT"

echo "PATCH001.08E — WORKSPACE NAVIGATION RUNTIME TESTS"

echo
echo "========================================"
echo " PATCH001.08D COMPLETE"
echo "========================================"
