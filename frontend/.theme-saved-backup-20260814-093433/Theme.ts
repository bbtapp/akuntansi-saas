export type ThemeMode = "light" | "dark"

export type ThemePreset =
  | "light"
  | "dark"
  | "aurora"
  | "custom"

export interface CustomTheme {
  primary: string
  background: string
  surface: string
  text: string
  mutedText: string
  border: string
}

export interface Theme {
  mode: ThemeMode
  preset: ThemePreset
  custom: CustomTheme

  toggle(): void

  setMode(mode: ThemeMode): void

  setPreset(preset: ThemePreset): void

  setCustomTheme(theme: CustomTheme): void
}
