#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.25 — THEME ENGINE INTEGRATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.25"

mkdir -p \
  "$BACKUP/theme" \
  "$BACKUP/app" \
  "$BACKUP/widgets"

backup() {
  FILE="$1"
  DEST="$2"

  if [ -f "$FILE" ]; then
    cp "$FILE" "$DEST"
    echo "✓ backup $FILE"
  fi
}

echo
echo "[1/8] BACKUP"

backup \
  src/shared/theme/config/index.ts \
  "$BACKUP/theme/config.index.ts"

backup \
  src/shared/theme/context/index.ts \
  "$BACKUP/theme/context.index.ts"

backup \
  src/shared/theme/contracts/index.ts \
  "$BACKUP/theme/contracts.index.ts"

backup \
  src/shared/theme/hooks/index.ts \
  "$BACKUP/theme/hooks.index.ts"

backup \
  src/shared/theme/hooks/useTheme/index.ts \
  "$BACKUP/theme/useTheme.index.ts"

backup \
  src/shared/theme/providers/index.ts \
  "$BACKUP/theme/providers.index.ts"

backup \
  src/shared/theme/providers/ThemeProvider/index.ts \
  "$BACKUP/theme/ThemeProvider.index.ts"

backup \
  src/shared/theme/services/index.ts \
  "$BACKUP/theme/services.index.ts"

backup \
  src/shared/theme/services/ThemeService.ts \
  "$BACKUP/theme/ThemeService.ts"

backup \
  src/shared/theme/providers/ThemeProvider/ThemeProvider.tsx \
  "$BACKUP/theme/ThemeProvider.tsx"

backup \
  src/main.tsx \
  "$BACKUP/app/main.tsx"

backup \
  src/widgets/statusbar/StatusBarHost.tsx \
  "$BACKUP/widgets/StatusBarHost.tsx"


echo
echo "[2/8] REPAIR THEME BARRELS"

cat > src/shared/theme/config/index.ts <<'EOF'
export * from "./themes"
EOF

cat > src/shared/theme/context/index.ts <<'EOF'
export * from "./ThemeContext"
EOF

cat > src/shared/theme/contracts/index.ts <<'EOF'
export * from "./Theme"
EOF

cat > src/shared/theme/hooks/useTheme/index.ts <<'EOF'
export * from "./useTheme"
EOF

cat > src/shared/theme/hooks/index.ts <<'EOF'
export * from "./useTheme"
EOF

cat > src/shared/theme/providers/ThemeProvider/index.ts <<'EOF'
export * from "./ThemeProvider"
EOF

cat > src/shared/theme/providers/index.ts <<'EOF'
export * from "./ThemeProvider"
EOF

cat > src/shared/theme/services/index.ts <<'EOF'
export * from "./ThemeService"
EOF

echo "✓ Theme barrels repaired"


echo
echo "[3/8] REBUILD THEME SERVICE"

cat > src/shared/theme/services/ThemeService.ts <<'EOF'
import type { ThemeMode } from "../contracts/Theme"
import { DEFAULT_THEME } from "../config/themes"

const STORAGE_KEY = "erp-theme"

function isThemeMode(value: string | null): value is ThemeMode {
  return value === "light" || value === "dark"
}

function applyToDocument(mode: ThemeMode): void {
  if (typeof document === "undefined") {
    return
  }

  const root = document.documentElement

  root.classList.toggle("dark", mode === "dark")
  root.dataset.theme = mode
  root.style.colorScheme = mode
}

export const ThemeService = {
  load(): ThemeMode {
    if (typeof window === "undefined") {
      return DEFAULT_THEME
    }

    const stored = window.localStorage.getItem(STORAGE_KEY)

    return isThemeMode(stored)
      ? stored
      : DEFAULT_THEME
  },

  apply(mode: ThemeMode): void {
    applyToDocument(mode)
  },

  save(mode: ThemeMode): void {
    if (typeof window !== "undefined") {
      window.localStorage.setItem(
        STORAGE_KEY,
        mode,
      )
    }

    applyToDocument(mode)
  },
}
EOF

echo "✓ ThemeService canonicalized"


echo
echo "[4/8] REBUILD THEME PROVIDER"

cat > src/shared/theme/providers/ThemeProvider/ThemeProvider.tsx <<'EOF'
import {
  useEffect,
  useMemo,
  useState,
} from "react"

import type {
  ReactNode,
} from "react"

import {
  ThemeContext,
} from "../../context"

import {
  ThemeService,
} from "../../services"

import type {
  ThemeMode,
} from "../../contracts"

interface ThemeProviderProps {
  children: ReactNode
}

export function ThemeProvider({
  children,
}: ThemeProviderProps) {
  const [mode, setModeState] =
    useState<ThemeMode>(() =>
      ThemeService.load(),
    )

  useEffect(() => {
    ThemeService.apply(mode)
  }, [mode])

  const value = useMemo(
    () => ({
      mode,

      toggle() {
        setModeState((current) => {
          const next =
            current === "light"
              ? "dark"
              : "light"

          ThemeService.save(next)

          return next
        })
      },

      setMode(next: ThemeMode) {
        ThemeService.save(next)
        setModeState(next)
      },
    }),
    [mode],
  )

  return (
    <ThemeContext.Provider value={value}>
      {children}
    </ThemeContext.Provider>
  )
}
EOF

echo "✓ ThemeProvider rebuilt"


echo
echo "[5/8] INTEGRATE APPLICATION ROOT"

cat > src/main.tsx <<'EOF'
import { StrictMode } from "react"
import { createRoot } from "react-dom/client"

import {
  RouterProvider,
} from "@tanstack/react-router"

import "./index.css"

import {
  router,
} from "@/app/bootstrap/router"

import {
  ThemeProvider,
} from "@/shared/theme"

createRoot(
  document.getElementById("root")!,
).render(
  <StrictMode>
    <ThemeProvider>
      <RouterProvider router={router} />
    </ThemeProvider>
  </StrictMode>,
)
EOF

echo "✓ ThemeProvider integrated at application root"


echo
echo "[6/8] CONNECT STATUS BAR"

cat > src/widgets/statusbar/StatusBarHost.tsx <<'EOF'
import {
  useTheme,
} from "@/shared/theme"

export function StatusBarHost() {
  const {
    mode,
    toggle,
  } = useTheme()

  return (
    <footer className="flex h-9 items-center justify-between border-t bg-background px-6 text-xs text-foreground">

      <span>
        Workspace : Default
      </span>

      <span>
        Ready
      </span>

      <button
        type="button"
        onClick={toggle}
        className="rounded px-2 py-1 transition-colors hover:bg-muted"
        aria-label={`Switch to ${
          mode === "light"
            ? "dark"
            : "light"
        } theme`}
      >
        {mode === "light"
          ? "Light Theme"
          : "Dark Theme"}
      </button>

      <span>
        v0.1.0
      </span>

    </footer>
  )
}
EOF

echo "✓ StatusBar connected to Theme Engine"


echo
echo "[7/8] TYPESCRIPT GATE"

npx tsc -b --pretty false 2>&1 \
  | tee /tmp/patch00025-tsc.log || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    /tmp/patch00025-tsc.log || true
)

echo "TypeScript errors : $TSC_ERRORS"


echo
echo "[8/8] PRODUCTION BUILD GATE"

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then

  npm run build 2>&1 \
    | tee /tmp/patch00025-build.log

  BUILD_EXIT=${PIPESTATUS[0]}

else

  echo "Build skipped because TypeScript has errors."

fi


echo
echo "========================================"
echo " PATCH000.25 RESULT"
echo "========================================"

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "THEME BARRELS"
grep -Rni 'export' \
  src/shared/theme/config/index.ts \
  src/shared/theme/context/index.ts \
  src/shared/theme/contracts/index.ts \
  src/shared/theme/hooks/index.ts \
  src/shared/theme/hooks/useTheme/index.ts \
  src/shared/theme/providers/index.ts \
  src/shared/theme/providers/ThemeProvider/index.ts \
  src/shared/theme/services/index.ts \
  2>/dev/null || true

echo
echo "ROOT INTEGRATION"
grep -n \
  'ThemeProvider' \
  src/main.tsx || true

echo
echo "DOM CONTRACT"
grep -nE \
  'classList|dataset.theme|colorScheme' \
  src/shared/theme/services/ThemeService.ts || true

echo
echo "STATUS BAR"
grep -nE \
  'useTheme|Light Theme|Dark Theme|toggle' \
  src/widgets/statusbar/StatusBarHost.tsx || true

echo
echo "----------------------------------------"

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT HAS $TSC_ERRORS ERROR(S)"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD NOT CLEAN"
fi

if [ "$TSC_ERRORS" -eq 0 ] && \
   [ "$BUILD_EXIT" -eq 0 ]; then

  echo
  echo "✓ PATCH000.25 SUCCESS"
  echo
  echo "THEME ENGINE : INTEGRATED"

else

  echo
  echo "PATCH000.25 requires analysis."
  echo "Do not continue to PATCH000.26."

fi

echo "========================================"
echo " PATCH000.25 SELESAI"
echo "========================================"
