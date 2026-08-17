import { themes } from "./themes"

const STORAGE_KEY = "erp-theme"

export function getCurrentTheme() {
  const id = localStorage.getItem(STORAGE_KEY) ?? "light"
  return themes.find(t => t.id === id) ?? themes[0]
}

export function setCurrentTheme(id: string) {
  localStorage.setItem(STORAGE_KEY, id)
}

export function getThemes() {
  return themes
}
