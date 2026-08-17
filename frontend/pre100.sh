#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.100 — PRE FINAL INTEGRITY AUDIT"
echo "========================================"

echo
echo "[1/10] WORKSPACE PROVIDER"
sed -n '1,420p' \
  src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx

echo
echo "[2/10] WORKSPACE SERVICE"
sed -n '1,420p' \
  src/shared/workspace/services/WorkspaceService.ts

echo
echo "[3/10] WORKSPACE REGISTRY"
sed -n '1,420p' \
  src/shared/workspace/registry/WorkspaceRegistry.ts

echo
echo "[4/10] WORKSPACE RUNTIME"
sed -n '1,320p' \
  src/shared/workspace/runtime/WorkspaceRuntime.ts

echo
echo "[5/10] WORKSPACE RUNTIME OWNER"
sed -n '1,360p' \
  src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts

echo
echo "[6/10] WORKSPACE ENGINE"
sed -n '1,420p' \
  src/shared/platform/engines/workspace/WorkspaceEngine.ts

echo
echo "[7/10] WORKSPACE CONTRACTS"
for file in src/shared/workspace/contracts/*.ts; do
  echo
  echo "----- $file -----"
  sed -n '1,320p' "$file"
done

echo
echo "[8/10] WORKSPACE EXPORT SURFACE"
for file in \
  src/shared/workspace/index.ts \
  src/shared/workspace/registry/index.ts \
  src/shared/workspace/services/index.ts \
  src/shared/workspace/runtime/index.ts \
  src/shared/workspace/providers/index.ts \
  src/shared/workspace/providers/WorkspaceProvider/index.ts
do
  if [ -f "$file" ]; then
    echo
    echo "----- $file -----"
    cat "$file"
  fi
done

echo
echo "[9/10] AUTHORITY + REACTIVE REFERENCES"

echo
echo "----- runtime constructions -----"
grep -R -n \
  'new WorkspaceRuntime' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  --exclude='*.test.ts' \
  --exclude='*.test.tsx' \
  || true

echo
echo "----- registry constructions -----"
grep -R -n \
  'new WorkspaceRegistry' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  --exclude='*.test.ts' \
  --exclude='*.test.tsx' \
  || true

echo
echo "----- service constructions -----"
grep -R -n \
  'new WorkspaceService' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  --exclude='*.test.ts' \
  --exclude='*.test.tsx' \
  || true

echo
echo "----- reactive contract -----"
grep -R -n \
  -E 'useSyncExternalStore|subscribe|getSnapshot|notify|publish|revision|setRevision' \
  src/shared/workspace \
  --include='*.ts' \
  --include='*.tsx' \
  || true

echo
echo "----- selection contract -----"
grep -R -n \
  -E '\.select\(|clearSelection\(|getActive\(' \
  src/shared/workspace \
  --include='*.ts' \
  --include='*.tsx' \
  || true

echo
echo "----- membership mutation -----"
grep -R -n \
  -E '\.register\(|\.unregister\(|\.clear\(' \
  src/shared/workspace \
  --include='*.ts' \
  --include='*.tsx' \
  || true

echo
echo "----- owner reset -----"
grep -R -n \
  'workspaceRuntimeOwner\.reset' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  --exclude='*.test.ts' \
  --exclude='*.test.tsx' \
  || true

echo
echo "[10/10] TYPESCRIPT + BUILD"

npx tsc --noEmit
TSC_EXIT=$?

echo
echo "TypeScript exit : $TSC_EXIT"

npm run build
BUILD_EXIT=$?

echo
echo "Build exit      : $BUILD_EXIT"

echo
echo "========================================"
echo " PATCH000.100 PRE AUDIT COMPLETE"
echo "========================================"
echo
echo "NO FILE MODIFIED"
echo
echo "TypeScript exit : $TSC_EXIT"
echo "Build exit      : $BUILD_EXIT"
echo "========================================"
