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

  const rightById =
    new Map(
      right.map(
        workspace => [
          workspace.id,
          workspace,
        ] as const,
      ),
    )

  if (rightById.size !== right.length) {
    return false
  }

  const leftIds =
    new Set(
      left.map(
        workspace => workspace.id,
      ),
    )

  if (leftIds.size !== left.length) {
    return false
  }

  return left.every(
    workspace => {
      const candidate =
        rightById.get(
          workspace.id,
        )

      return (
        candidate !== undefined &&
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

    const configuration =
      workspaces.map(
        workspace => ({
          ...workspace,
        }),
      )

    const runtime =
      new WorkspaceRuntime(
        workspaces,
      )

    this.configuration =
      configuration

    this.runtime =
      runtime

    return runtime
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
