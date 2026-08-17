export type ThemeMode = "light" | "dark"

export type ThemePreset =
  | "light"
  | "dark"
  | "aurora"

export interface Theme {
  mode: ThemeMode
  preset: ThemePreset

  toggle(): void

  setMode(mode: ThemeMode): void

  setPreset(preset: ThemePreset): void
}
