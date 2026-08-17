#!/usr/bin/env bash
set -e

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH002.00A — TOOLCHAIN REPAIR"
echo "========================================"

mkdir -p .patch-backups/PATCH002.00A
cp vite.config.ts .patch-backups/PATCH002.00A/

python3 - <<'PY'
from pathlib import Path

p = Path("vite.config.ts")
s = p.read_text()

s = s.replace(
    'import { defineConfig } from "vite"',
    'import { defineConfig } from "vitest/config"',
)

p.write_text(s)
PY

echo
echo "[TypeScript]"
npx tsc --noEmit

echo
echo "[Build]"
npm run build

echo
echo "[Vitest]"
npx vitest --run
