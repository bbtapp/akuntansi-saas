import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

export class WorkspaceRegistry {
  private readonly workspaces =
    new Map<WorkspaceId, Workspace>()

  register(
    workspace: Workspace,
  ): void {
    if (this.workspaces.has(workspace.id)) {
      throw new Error(
        `Workspace already registered: ${workspace.id}`,
      )
    }

    const snapshot: Workspace = {
      ...workspace,
    }

    this.workspaces.set(
      snapshot.id,
      snapshot,
    )
  }

  unregister(
    workspaceId: WorkspaceId,
  ): void {
    this.workspaces.delete(
      workspaceId,
    )
  }

  get(
    workspaceId: WorkspaceId,
  ): Workspace | undefined {
    return this.workspaces.get(
      workspaceId,
    )
  }

  has(
    workspaceId: WorkspaceId,
  ): boolean {
    return this.workspaces.has(
      workspaceId,
    )
  }

  list(): readonly Workspace[] {
    return Array.from(
      this.workspaces.values(),
    )
  }

  clear(): void {
    this.workspaces.clear()
  }
}
