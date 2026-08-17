import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

type WorkspaceServiceListener =
  () => void

export class WorkspaceService {
  private activeWorkspaceId:
    WorkspaceId | null = null

  private readonly registry:
    WorkspaceRegistry

  private readonly listeners =
    new Set<WorkspaceServiceListener>()

  private revision = 0

  constructor(
    registry: WorkspaceRegistry,
  ) {
    this.registry = registry

    this.registry.subscribe(
      () => {
        this.publish()
      },
    )
  }

  subscribe(
    listener: WorkspaceServiceListener,
  ): () => void {
    this.listeners.add(listener)

    return () => {
      this.listeners.delete(listener)
    }
  }

  getSnapshot(): number {
    return this.revision
  }

  private publish(): void {
    this.revision += 1

    for (const listener of this.listeners) {
      listener()
    }
  }

  list(): readonly Workspace[] {
    return this.registry.list()
  }

  get(
    workspaceId: WorkspaceId,
  ): Workspace | undefined {
    return this.registry.get(
      workspaceId,
    )
  }

  getActive(): Workspace | null {
    if (!this.activeWorkspaceId) {
      return null
    }

    return (
      this.registry.get(
        this.activeWorkspaceId,
      ) ?? null
    )
  }

  select(
    workspaceId: WorkspaceId,
  ): Workspace {
    const workspace =
      this.registry.get(workspaceId)

    if (!workspace) {
      throw new Error(
        `Workspace not found: ${workspaceId}`,
      )
    }

    if (!workspace.enabled) {
      throw new Error(
        `Workspace disabled: ${workspaceId}`,
      )
    }

    if (
      this.activeWorkspaceId ===
      workspaceId
    ) {
      return workspace
    }

    this.activeWorkspaceId =
      workspaceId

    this.publish()

    return workspace
  }

  clearSelection(): void {
    if (this.activeWorkspaceId === null) {
      return
    }

    this.activeWorkspaceId = null

    this.publish()
  }
}
