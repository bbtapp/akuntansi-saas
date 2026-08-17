export interface ThemeDefinition {
  id: string
  name: string
  primary: string
  background: string
  surface: string
  text: string
}

export const themes: ThemeDefinition[] = [
  {
    id: "light",
    name: "Light",
    primary: "#2563eb",
    background: "#f8fafc",
    surface: "#ffffff",
    text: "#0f172a"
  },
  {
    id: "dark",
    name: "Dark",
    primary: "#3b82f6",
    background: "#0f172a",
    surface: "#1e293b",
    text: "#f8fafc"
  },
  {
    id: "emerald",
    name: "Emerald",
    primary: "#059669",
    background: "#ecfdf5",
    surface: "#ffffff",
    text: "#064e3b"
  }
]
