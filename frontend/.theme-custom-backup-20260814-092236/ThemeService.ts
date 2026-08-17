import type {
  ThemeMode,
  ThemePreset,
} from "../contracts/Theme"

import {
  DEFAULT_THEME,
  getThemeDefinition,
} from "../config/themes"

const STORAGE_KEY = "erp-theme"

function isThemePreset(
  value: string | null,
): value is ThemePreset {
  return (
    value === "light" ||
    value === "dark" ||
    value === "aurora"
  )
}

function applyToDocument(
  preset: ThemePreset,
): void {
  if (typeof document === "undefined") {
    return
  }

  const definition =
    getThemeDefinition(preset)

  const root =
    document.documentElement

  root.classList.toggle(
    "dark",
    definition.mode === "dark",
  )

  root.dataset.theme = preset
  root.dataset.themeMode =
    definition.mode

  root.style.colorScheme =
    definition.mode
}

export const ThemeService = {
  load(): ThemePreset {
    if (typeof window === "undefined") {
      return DEFAULT_THEME
    }

    const stored =
      window.localStorage.getItem(
        STORAGE_KEY,
      )

    return isThemePreset(stored)
      ? stored
      : DEFAULT_THEME
  },

  apply(
    preset: ThemePreset,
  ): void {
    applyToDocument(preset)
  },

  save(
    preset: ThemePreset,
  ): void {
    if (typeof window !== "undefined") {
      window.localStorage.setItem(
        STORAGE_KEY,
        preset,
      )
    }

    applyToDocument(preset)
  },

  getMode(
    preset: ThemePreset,
  ): ThemeMode {
    return getThemeDefinition(preset).mode
  },
}
