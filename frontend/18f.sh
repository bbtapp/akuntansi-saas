cd /workspaces/akuntansi-saas/frontend || exit 1

cat > 18fr.sh <<'BASH'
#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.18FR — AUTHZ BARREL REPAIR"
echo "========================================"

BACKUP=".patch-backups/PATCH000.18FR"

mkdir -p "$BACKUP/context"
mkdir -p "$BACKUP/config"

echo
echo "[1/5] BACKUP"

cp src/shared/authz/context/index.ts \
  "$BACKUP/context/index.ts" 2>/dev/null || true

cp src/shared/authz/config/index.ts \
  "$BACKUP/config/index.ts" 2>/dev/null || true

echo "✓ backup selesai"


echo
echo "[2/5] CURRENT CONFIG"

echo "--- context/index.ts ---"
cat src/shared/authz/context/index.ts 2>/dev/null || true

echo
echo "--- config/index.ts ---"
cat src/shared/authz/config/index.ts 2>/dev/null || true

echo
echo "--- roles.ts ---"
cat src/shared/authz/config/roles.ts 2>/dev/null || true

echo
echo "--- permissions.ts ---"
cat src/shared/authz/config/permissions.ts 2>/dev/null || true


echo
echo "[3/5] REPAIR BARRELS"

cat > src/shared/authz/context/index.ts <<'EOF'
export * from "./AuthorizationContext"
EOF

cat > src/shared/authz/config/index.ts <<'EOF'
export * from "./permissions"
export * from "./roles"
EOF

echo "✓ context barrel repaired"
echo "✓ config barrel repaired"


echo
echo "[4/5] TYPESCRIPT"

npx tsc -b --pretty false 2>&1 \
  | tee /tmp/patch00018fr-tsc.log || true

TOTAL=$(grep -c 'error TS' \
  /tmp/patch00018fr-tsc.log || true)

AUTHZ=$(grep -c '^src/shared/authz/.*error TS' \
  /tmp/patch00018fr-tsc.log || true)

STUDIO=$(grep -c '^src/studio/.*error TS' \
  /tmp/patch00018fr-tsc.log || true)


echo
echo "[5/5] BUILD"

BUILD_EXIT=99

if [ "$TOTAL" -eq 0 ]; then
  npm run build > /tmp/patch00018fr-build.log 2>&1
  BUILD_EXIT=$?
else
  echo "Build skipped karena TypeScript belum clean."
fi


echo
echo "========================================"
echo " PATCH000.18FR RESULT"
echo "========================================"

echo "TypeScript errors : $TOTAL"
echo "Authz errors      : $AUTHZ"
echo "Studio errors     : $STUDIO"
echo "Build exit        : $BUILD_EXIT"

if [ "$TOTAL" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT HAS $TOTAL ERROR(S)"
fi

if [ "$AUTHZ" -eq 0 ]; then
  echo "✓ AUTHZ CLEAN"
fi

if [ "$STUDIO" -eq 0 ]; then
  echo "✓ STUDIO CLEAN"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ BUILD CLEAN"
elif [ "$BUILD_EXIT" -ne 99 ]; then
  echo "⚠ BUILD FAILED"
  echo
  tail -80 /tmp/patch00018fr-build.log
fi

echo
echo "========================================"
echo " PATCH000.18FR SELESAI"
echo "========================================"
BASH

chmod +x 18fr.sh