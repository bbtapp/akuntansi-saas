import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRuntime,
} from "./WorkspaceRuntime"

export class WorkspaceRuntimeOwner {
  private runtime:
    WorkspaceRuntime | null = null

  getRuntime(
    workspaces: readonly Workspace[],
  ): WorkspaceRuntime {
    if (this.runtime) {
      return this.runtime
    }

    this.runtime =
      new WorkspaceRuntime(
        workspaces,
      )

    return this.runtime
  }

  peek():
    WorkspaceRuntime | null {
    return this.runtime
  }

  reset(): void {
    this.runtime = null
  }
}

export const workspaceRuntimeOwner =
  new WorkspaceRuntimeOwner()
