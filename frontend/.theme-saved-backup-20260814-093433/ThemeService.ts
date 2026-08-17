import type {
  CustomTheme,
  ThemeMode,
  ThemePreset,
} from "../contracts/Theme"

import {
  DEFAULT_CUSTOM_THEME,
  DEFAULT_THEME,
  getThemeDefinition,
} from "../config/themes"

const STORAGE_KEY = "erp-theme"
const CUSTOM_STORAGE_KEY = "erp-theme-custom"

function isThemePreset(
  value: string | null,
): value is ThemePreset {
  return (
    value === "light" ||
    value === "dark" ||
    value === "aurora" ||
    value === "custom"
  )
}

function isHexColor(
  value: unknown,
): value is string {
  return (
    typeof value === "string" &&
    /^#[0-9a-fA-F]{6}$/.test(value)
  )
}

function loadCustomTheme(): CustomTheme {
  if (typeof window === "undefined") {
    return DEFAULT_CUSTOM_THEME
  }

  try {
    const stored =
      window.localStorage.getItem(
        CUSTOM_STORAGE_KEY,
      )

    if (!stored) {
      return DEFAULT_CUSTOM_THEME
    }

    const parsed = JSON.parse(stored)

    if (
      !isHexColor(parsed?.primary) ||
      !isHexColor(parsed?.background) ||
      !isHexColor(parsed?.surface) ||
      !isHexColor(parsed?.text) ||
      !isHexColor(parsed?.mutedText) ||
      !isHexColor(parsed?.border)
    ) {
      return DEFAULT_CUSTOM_THEME
    }

    return parsed
  } catch {
    return DEFAULT_CUSTOM_THEME
  }
}

function applyCustomTheme(
  theme: CustomTheme,
): void {
  if (typeof document === "undefined") {
    return
  }

  const root =
    document.documentElement

  root.style.setProperty(
    "--color-primary",
    theme.primary,
  )

  root.style.setProperty(
    "--color-primary-hover",
    theme.primary,
  )

  root.style.setProperty(
    "--color-background",
    theme.background,
  )

  root.style.setProperty(
    "--color-surface",
    theme.surface,
  )

  root.style.setProperty(
    "--color-text",
    theme.text,
  )

  root.style.setProperty(
    "--color-text-muted",
    theme.mutedText,
  )

  root.style.setProperty(
    "--color-border",
    theme.border,
  )

  root.style.setProperty(
    "--primary",
    theme.primary,
  )

  root.style.setProperty(
    "--primary-foreground",
    "#ffffff",
  )

  root.style.setProperty(
    "--background",
    theme.background,
  )

  root.style.setProperty(
    "--foreground",
    theme.text,
  )

  root.style.setProperty(
    "--card",
    theme.surface,
  )

  root.style.setProperty(
    "--card-foreground",
    theme.text,
  )

  root.style.setProperty(
    "--border",
    theme.border,
  )

  root.style.setProperty(
    "--input",
    theme.border,
  )

  root.style.setProperty(
    "--ring",
    theme.primary,
  )

  root.style.setProperty(
    "--sidebar-primary",
    theme.primary,
  )
}

function applyToDocument(
  preset: ThemePreset,
  custom: CustomTheme,
): void {
  if (typeof document === "undefined") {
    return
  }

  const definition =
    getThemeDefinition(preset)

  const root =
    document.documentElement

  const mode =
    preset === "custom"
      ? "light"
      : definition.mode

  root.classList.toggle(
    "dark",
    mode === "dark",
  )

  root.dataset.theme = preset
  root.dataset.themeMode = mode

  root.style.colorScheme = mode

  if (preset === "custom") {
    applyCustomTheme(custom)
  } else {
    clearCustomTheme()
  }
}

function clearCustomTheme(): void {
  if (typeof document === "undefined") {
    return
  }

  const root =
    document.documentElement

  const customProperties = [
    "--color-primary",
    "--color-primary-hover",
    "--color-background",
    "--color-surface",
    "--color-text",
    "--color-text-muted",
    "--color-border",
    "--primary",
    "--primary-foreground",
    "--background",
    "--foreground",
    "--card",
    "--card-foreground",
    "--border",
    "--input",
    "--ring",
    "--sidebar-primary",
  ]

  customProperties.forEach(
    (property) => {
      root.style.removeProperty(property)
    },
  )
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

  loadCustom(): CustomTheme {
    return loadCustomTheme()
  },

  apply(
    preset: ThemePreset,
    custom: CustomTheme = loadCustomTheme(),
  ): void {
    applyToDocument(preset, custom)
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

    applyToDocument(
      preset,
      loadCustomTheme(),
    )
  },

  saveCustom(
    theme: CustomTheme,
  ): void {
    if (typeof window !== "undefined") {
      window.localStorage.setItem(
        CUSTOM_STORAGE_KEY,
        JSON.stringify(theme),
      )
    }

    applyToDocument(
      "custom",
      theme,
    )
  },

  getMode(
    preset: ThemePreset,
  ): ThemeMode {
    if (preset === "custom") {
      return "light"
    }

    return getThemeDefinition(preset).mode
  },
}
