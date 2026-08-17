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
