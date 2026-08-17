import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

import {
  WorkspaceService,
} from "../services"

export class WorkspaceRuntime {
  readonly registry:
    WorkspaceRegistry

  readonly service:
    WorkspaceService

  constructor(
    workspaces: readonly Workspace[],
  ) {
    const registry =
      new WorkspaceRegistry()

    for (const workspace of workspaces) {
      registry.register(workspace)
    }

    this.registry = registry
    this.service =
      new WorkspaceService(registry)
  }
}
