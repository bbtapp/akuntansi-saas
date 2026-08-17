import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRuntime,
} from "./WorkspaceRuntime"

function configurationsEqual(
  left: readonly Workspace[],
  right: readonly Workspace[],
): boolean {
  if (left.length !== right.length) {
    return false
  }

  return left.every(
    (workspace, index) => {
      const candidate =
        right[index]

      return (
        candidate !== undefined &&
        workspace.id === candidate.id &&
        workspace.name === candidate.name &&
        workspace.enabled === candidate.enabled
      )
    },
  )
}

export class WorkspaceRuntimeOwner {
  private runtime:
    WorkspaceRuntime | null = null

  private configuration:
    readonly Workspace[] | null = null

  getRuntime(
    workspaces: readonly Workspace[],
  ): WorkspaceRuntime {
    if (this.runtime) {
      if (
        !this.configuration ||
        !configurationsEqual(
          this.configuration,
          workspaces,
        )
      ) {
        throw new Error(
          "Workspace runtime configuration conflict",
        )
      }

      return this.runtime
    }

    this.configuration =
      workspaces.map(
        workspace => ({
          ...workspace,
        }),
      )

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
    this.configuration = null
  }
}

export const workspaceRuntimeOwner =
  new WorkspaceRuntimeOwner()
