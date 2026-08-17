#!/usr/bin/env bash
set -u

echo "========================================"
echo " PATCH001.08A — WORKSPACE ENGINE AUDIT"
echo "========================================"

echo
echo "[1/8] MODULE REGISTRY"
sed -n '1,320p' \
src/shared/module/registry/module-registry.ts

echo
echo "[2/8] MODULE CONTRACT"
sed -n '1,320p' \
src/shared/module/module.types.ts

echo
echo "[3/8] NAVIGATION SERVICE"
sed -n '1,320p' \
src/shared/navigation/navigation.service.ts

echo
echo "[4/8] WORKSPACE REFERENCES"
grep -R -n -E 'workspace|Workspace' src 2>/dev/null || true

echo
echo "[5/8] PROVIDERS"
find src/shared -type f | grep Provider || true

echo
echo "[6/8] LOCAL STORAGE"
grep -R -n 'localStorage' src 2>/dev/null || true

echo
echo "[7/8] CURRENT AUTHORITY"

cat <<'EOF'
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
EOF

echo
echo "[8/8] TARGET AUTHORITY"

cat <<'EOF'
Workspace
      │
      ▼
WorkspaceProvider
      │
      ▼
WorkspaceService
      │
      ▼
moduleRegistry
      │
      ▼
NavigationService
      │
      ▼
Sidebar
EOF

echo
echo "========================================"
echo " PATCH001.08A AUDIT COMPLETE"
echo " NO FILE MODIFIED"
echo "========================================"
