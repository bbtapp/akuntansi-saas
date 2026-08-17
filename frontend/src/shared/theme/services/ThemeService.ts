import type {
  CustomTheme,
  SavedTheme,
  ThemeMode,
  ThemePreset,
} from "../contracts/Theme"

import {
  AVAILABLE_THEMES,
  DEFAULT_CUSTOM_THEME,
  DEFAULT_THEME,
  getThemeDefinition,
} from "../config/themes"

const STORAGE_KEY = "erp-theme"
const CUSTOM_STORAGE_KEY = "erp-theme-custom"
const SAVED_THEMES_STORAGE_KEY =
  "erp-theme-saved"

function isThemePreset(
  value: string | null,
): value is ThemePreset {
  return AVAILABLE_THEMES.some(
    (theme) => theme.id === value,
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

function loadSavedThemes(): SavedTheme[] {
  if (typeof window === "undefined") {
    return []
  }

  try {
    const stored =
      window.localStorage.getItem(
        SAVED_THEMES_STORAGE_KEY,
      )

    if (!stored) {
      return []
    }

    const parsed = JSON.parse(stored)

    if (!Array.isArray(parsed)) {
      return []
    }

    return parsed.filter(
      (item): item is SavedTheme =>
        typeof item?.id === "string" &&
        typeof item?.name === "string" &&
        typeof item?.createdAt === "string" &&
        isHexColor(item?.theme?.primary) &&
        isHexColor(item?.theme?.background) &&
        isHexColor(item?.theme?.surface) &&
        isHexColor(item?.theme?.text) &&
        isHexColor(item?.theme?.mutedText) &&
        isHexColor(item?.theme?.border),
    )
  } catch {
    return []
  }
}

function saveSavedThemes(
  themes: SavedTheme[],
): void {
  if (typeof window !== "undefined") {
    window.localStorage.setItem(
      SAVED_THEMES_STORAGE_KEY,
      JSON.stringify(themes),
    )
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

function clearCustomTheme(): void {
  if (typeof document === "undefined") {
    return
  }

  const root =
    document.documentElement

  const properties = [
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

  properties.forEach(
    (property) => {
      root.style.removeProperty(property)
    },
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

  loadSavedThemes(): SavedTheme[] {
    return loadSavedThemes()
  },

  apply(
    preset: ThemePreset,
    custom: CustomTheme = loadCustomTheme(),
  ): void {
    applyToDocument(
      preset,
      custom,
    )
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

    if (typeof window !== "undefined") {
      window.localStorage.setItem(
        STORAGE_KEY,
        "custom",
      )
    }

    applyToDocument(
      "custom",
      theme,
    )
  },

  saveNamedTheme(
    name: string,
    theme: CustomTheme,
  ): SavedTheme {
    const cleanName =
      name.trim() || "My Custom Theme"

    const saved: SavedTheme = {
      id:
        typeof crypto !== "undefined" &&
        typeof crypto.randomUUID === "function"
          ? crypto.randomUUID()
          : `theme-${Date.now()}`,
      name: cleanName,
      theme,
      createdAt:
        new Date().toISOString(),
    }

    const themes =
      loadSavedThemes()

    saveSavedThemes([
      saved,
      ...themes.filter(
        (item) =>
          item.name.toLowerCase() !==
          cleanName.toLowerCase(),
      ),
    ])

    return saved
  },

  deleteSavedTheme(
    id: string,
  ): void {
    const themes =
      loadSavedThemes()

    saveSavedThemes(
      themes.filter(
        (theme) => theme.id !== id,
      ),
    )
  },

  applySavedTheme(
    id: string,
  ): CustomTheme | null {
    const saved =
      loadSavedThemes().find(
        (theme) => theme.id === id,
      )

    if (!saved) {
      return null
    }

    this.saveCustom(
      saved.theme,
    )

    return saved.theme
  },

  getMode(
    preset: ThemePreset,
  ): ThemeMode {
    if (preset === "custom") {
      return "light"
    }

    return getThemeDefinition(
      preset,
    ).mode
  },
}
