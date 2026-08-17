import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

type WorkspaceRegistryListener =
  () => void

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

  private readonly listeners =
    new Set<WorkspaceRegistryListener>()

  subscribe(
    listener: WorkspaceRegistryListener,
  ): () => void {
    this.listeners.add(listener)

    return () => {
      this.listeners.delete(listener)
    }
  }

  private notify(): void {
    for (const listener of this.listeners) {
      listener()
    }
  }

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

    this.notify()
  }

  unregister(
    workspaceId: WorkspaceId,
  ): void {
    const removed =
      this.workspaces.delete(
        workspaceId,
      )

    if (removed) {
      this.notify()
    }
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
    if (this.workspaces.size === 0) {
      return
    }

    this.workspaces.clear()
    this.notify()
  }
}
