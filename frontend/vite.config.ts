import path from "node:path"

import { defineConfig } from "vitest/config"
import react from "@vitejs/plugin-react"
import tailwindcss from "@tailwindcss/vite"
import { TanStackRouterVite } from "@tanstack/router-plugin/vite"

export default defineConfig({
  server: {
    host: "0.0.0.0",
    allowedHosts: [".app.github.dev"],
    proxy: {
      "/api": {
        target: "http://127.0.0.1:8000",
        changeOrigin: true,
      },
    },
  },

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

    setupFiles: [
      "./src/test/setup.ts",
    ],

    exclude: [
      "**/node_modules/**",
      "**/dist/**",
      "**/.patch-backups/**",
    ],
  },
})
