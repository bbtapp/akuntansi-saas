export type ThemeMode = "light" | "dark"

export type ThemePreset =
  | "light"
  | "dark"
  | "aurora"
  | "emerald"
  | "midnight"
  | "ocean"
  | "rose"
  | "sunset"
  | "forest"
  | "graphite"
  | "corporate"
  | "sapphire"
  | "lavender"
  | "copper"
  | "arctic"
  | "cyberpunk"
  | "coffee"
  | "plum"
  | "monochrome"
  | "custom"

export interface CustomTheme {
  primary: string
  background: string
  surface: string
  text: string
  mutedText: string
  border: string
}

export interface SavedTheme {
  id: string
  name: string
  theme: CustomTheme
  createdAt: string
}

export interface Theme {
  mode: ThemeMode
  preset: ThemePreset
  custom: CustomTheme
  savedThemes: SavedTheme[]

  toggle(): void

  setMode(mode: ThemeMode): void

  setPreset(preset: ThemePreset): void

  setCustomTheme(theme: CustomTheme): void

  saveCustomTheme(
    name: string,
    theme?: CustomTheme,
  ): void

  deleteSavedTheme(id: string): void

  applySavedTheme(
    id: string,
  ): void
}
