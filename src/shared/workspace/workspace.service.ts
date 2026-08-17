import { defaultWorkspaces } from "./default-workspaces"

const STORAGE_KEY = "erp-workspace"

export function getWorkspaces() {
  return defaultWorkspaces
}

export function getCurrentWorkspace() {
  const id = localStorage.getItem(STORAGE_KEY) ?? "main"

  return (
    defaultWorkspaces.find(w => w.id === id)
    ?? defaultWorkspaces[0]
  )
}

export function setCurrentWorkspace(id: string) {
  localStorage.setItem(STORAGE_KEY, id)
}
