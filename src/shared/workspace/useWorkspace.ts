import {
  getCurrentWorkspace,
  getWorkspaces,
  setCurrentWorkspace
} from "./workspace.service"

export function useWorkspace() {
  return {
    current: getCurrentWorkspace(),
    workspaces: getWorkspaces(),
    setCurrentWorkspace
  }
}
