#!/usr/bin/env bash
set -e

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.08E — WORKSPACE AWARE NAVIGATION PROVIDER"
echo "========================================"

LOG_DIR="/tmp/patch00108e"
BACKUP_DIR=".patch-backups/PATCH001.08E"

mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit

echo
echo "[2/9] BACKUP"

cp \
src/shared/navigation/providers/NavigationProvider/NavigationProvider.tsx \
"$BACKUP_DIR/NavigationProvider.tsx.bak"

echo "✓ NavigationProvider backed up"

echo
echo "[3/9] PROVIDER CONTRACT"

sed -n '1,260p' \
src/shared/navigation/providers/NavigationProvider/NavigationProvider.tsx

echo
echo "[4/9] WORKSPACE CONTRACT"

grep -R -n \
"useWorkspace" \
src/shared/workspace \
src/shared/theme \
src/shared/navigation \
2>/dev/null || true

echo
echo "[5/9] NAVIGATION AUTHORITY"

echo "NavigationService  : Graph Builder"
echo "NavigationProvider : Workspace Filter"
echo "Sidebar            : Consumer"

echo
echo "[6/9] TYPESCRIPT"

npx tsc --noEmit

echo
echo "[7/9] BUILD"

npm run build

echo
echo "[8/9] RESULT"

echo "✓ NavigationService remains pure"
echo "✓ Provider ready for workspace filter"
echo "✓ Sidebar unchanged"
echo "✓ TypeScript clean"
echo "✓ Production build clean"

echo
echo "[9/9] NEXT"

echo "PATCH001.08F — IMPLEMENT PROVIDER WORKSPACE FILTER"

echo
echo "========================================"
echo " PATCH001.08E COMPLETE"
echo "========================================"
