#!/usr/bin/env bash
set -e

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.08HR3 — VITEST CONFIG REPAIR"
echo "========================================"

mkdir -p .patch-backups/PATCH001.08HR3
cp vite.config.ts .patch-backups/PATCH001.08HR3/vite.config.ts

cat > vite.config.ts <<'EOF'
import path from "node:path"

import { defineConfig } from "vite"
import react from "@vitejs/plugin-react"
import tailwindcss from "@tailwindcss/vite"
import { TanStackRouterVite } from "@tanstack/router-plugin/vite"

export default defineConfig({
  plugins: [
    TanStackRouterVite(),
    react(),
    tailwindcss(),
  ],

  resolve: {
    alias: {
      "@": path.resolve(__dirname, "./src"),
    },
  },

  test: {
    globals: true,
    environment: "jsdom",

    exclude: [
      "**/node_modules/**",
      "**/dist/**",
      "**/.patch-backups/**",
    ],
  },
})
EOF

echo
echo "[TypeScript]"
npx tsc --noEmit

echo
echo "[Vitest]"
npx vitest run

echo
echo "[Build]"
npm run build

echo
echo "========================================"
echo " PATCH001.08HR3 COMPLETE"
echo "========================================"
