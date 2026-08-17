import type {
  ThemeMode,
  ThemePreset,
} from "../contracts/Theme"

export interface ThemePresetDefinition {
  id: ThemePreset
  name: string
  mode: ThemeMode
}

export const DEFAULT_THEME: ThemePreset = "light"

export const AVAILABLE_THEMES: ThemePresetDefinition[] = [
  {
    id: "light",
    name: "Light Premium",
    mode: "light",
  },
  {
    id: "dark",
    name: "Dark Executive",
    mode: "dark",
  },
  {
    id: "aurora",
    name: "Aurora",
    mode: "dark",
  },
]

export function getThemeDefinition(
  preset: ThemePreset,
): ThemePresetDefinition {
  return (
    AVAILABLE_THEMES.find(
      (theme) => theme.id === preset,
    ) ?? AVAILABLE_THEMES[0]
  )
}
