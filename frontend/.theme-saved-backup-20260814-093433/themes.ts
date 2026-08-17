import type {
  ThemeMode,
  ThemePreset,
} from "../contracts/Theme"

export interface ThemePresetDefinition {
  id: ThemePreset
  name: string
  description: string
  mode: ThemeMode
}

export const DEFAULT_THEME: ThemePreset = "light"

export const DEFAULT_CUSTOM_THEME = {
  primary: "#2563eb",
  background: "#f8fafc",
  surface: "#ffffff",
  text: "#0f172a",
  mutedText: "#64748b",
  border: "#e2e8f0",
}

export const AVAILABLE_THEMES: ThemePresetDefinition[] = [
  {
    id: "light",
    name: "Light Premium",
    description: "Clean, bright and professional",
    mode: "light",
  },
  {
    id: "dark",
    name: "Dark Executive",
    description: "Elegant dark workspace",
    mode: "dark",
  },
  {
    id: "aurora",
    name: "Aurora",
    description: "Modern gradient-inspired workspace",
    mode: "dark",
  },
  {
    id: "custom",
    name: "Custom",
    description: "Create your own appearance",
    mode: "light",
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
