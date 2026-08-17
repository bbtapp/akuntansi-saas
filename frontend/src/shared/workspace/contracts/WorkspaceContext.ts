import type {
  Workspace,
  WorkspaceId,
} from "./Workspace"

export interface WorkspaceContextValue {
  readonly workspaces: readonly Workspace[]
  readonly activeWorkspace: Workspace | null

  selectWorkspace(
    workspaceId: WorkspaceId,
  ): void
}
