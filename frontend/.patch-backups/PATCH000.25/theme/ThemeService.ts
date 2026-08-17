import type { ThemeMode } from "../contracts/Theme"

const STORAGE_KEY = "erp-theme"

export const ThemeService = {
  load(): ThemeMode {
    return (localStorage.getItem(STORAGE_KEY) as ThemeMode) || "light"
  },

  save(mode: ThemeMode) {
    localStorage.setItem(STORAGE_KEY, mode)
    document.documentElement.dataset.theme = mode
  },
}
