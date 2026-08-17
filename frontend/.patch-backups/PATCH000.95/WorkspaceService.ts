import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

export class WorkspaceService {
  private activeWorkspaceId:
    WorkspaceId | null = null

  private readonly registry:
    WorkspaceRegistry

  constructor(
    registry: WorkspaceRegistry,
  ) {
    this.registry = registry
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

    this.activeWorkspaceId =
      workspaceId

    return workspace
  }

  clearSelection(): void {
    this.activeWorkspaceId = null
  }
}
