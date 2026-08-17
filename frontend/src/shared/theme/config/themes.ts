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
    description: "Elegant executive workspace",
    mode: "dark",
  },
  {
    id: "aurora",
    name: "Aurora",
    description: "Futuristic gradient atmosphere",
    mode: "dark",
  },
  {
    id: "emerald",
    name: "Emerald Business",
    description: "Finance and business focused",
    mode: "dark",
  },
  {
    id: "midnight",
    name: "Midnight Gold",
    description: "Luxury executive atmosphere",
    mode: "dark",
  },
  {
    id: "ocean",
    name: "Ocean Blue",
    description: "Calm and trustworthy",
    mode: "dark",
  },
  {
    id: "rose",
    name: "Rose Elegance",
    description: "Elegant modern appearance",
    mode: "light",
  },
  {
    id: "sunset",
    name: "Sunset",
    description: "Warm and energetic",
    mode: "dark",
  },
  {
    id: "forest",
    name: "Forest",
    description: "Natural and focused",
    mode: "dark",
  },
  {
    id: "graphite",
    name: "Graphite",
    description: "Minimal industrial",
    mode: "dark",
  },
  {
    id: "corporate",
    name: "Corporate Blue",
    description: "Classic enterprise style",
    mode: "light",
  },
  {
    id: "sapphire",
    name: "Sapphire",
    description: "Premium deep blue",
    mode: "dark",
  },
  {
    id: "lavender",
    name: "Lavender",
    description: "Soft creative workspace",
    mode: "light",
  },
  {
    id: "copper",
    name: "Copper Luxury",
    description: "Warm metallic elegance",
    mode: "dark",
  },
  {
    id: "arctic",
    name: "Arctic",
    description: "Crisp and refreshing",
    mode: "light",
  },
  {
    id: "cyberpunk",
    name: "Cyberpunk",
    description: "Bold futuristic interface",
    mode: "dark",
  },
  {
    id: "coffee",
    name: "Coffee",
    description: "Warm sophisticated workspace",
    mode: "dark",
  },
  {
    id: "plum",
    name: "Plum",
    description: "Deep refined purple",
    mode: "dark",
  },
  {
    id: "monochrome",
    name: "Monochrome",
    description: "Pure minimal black and white",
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
