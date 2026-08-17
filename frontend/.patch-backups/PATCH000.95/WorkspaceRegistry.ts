import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

function snapshotWorkspace(
  workspace: Workspace,
): Workspace {
  return Object.freeze({
    ...workspace,
  })
}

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

    const snapshot =
      snapshotWorkspace(workspace)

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
    const workspace =
      this.workspaces.get(
        workspaceId,
      )

    if (!workspace) {
      return undefined
    }

    return snapshotWorkspace(
      workspace,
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
      workspace =>
        snapshotWorkspace(
          workspace,
        ),
    )
  }

  clear(): void {
    this.workspaces.clear()
  }
}
