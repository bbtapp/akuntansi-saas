import type {
  ThemePreset,
} from "../contracts"

import {
  AVAILABLE_THEMES,
} from "../config/themes"

export const ThemeRegistry = {
  all() {
    return AVAILABLE_THEMES
  },

  has(
    preset: ThemePreset,
  ): boolean {
    return AVAILABLE_THEMES.some(
      (theme) => theme.id === preset,
    )
  },

  get(
    preset: ThemePreset,
  ) {
    return AVAILABLE_THEMES.find(
      (theme) => theme.id === preset,
    )
  },
}
