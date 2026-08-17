import type {
  Engine,
} from "../../contracts"

import {
  defaultWorkspaces,
  workspaceRuntimeOwner,
} from "../../../workspace"

import type {
  WorkspaceRuntime,
} from "../../../workspace"

export class WorkspaceEngine
  implements Engine {

  readonly id = "workspace"

  readonly name = "Workspace Engine"

  private initialized = false

  private runtime:
    WorkspaceRuntime | null = null

  get isInitialized(): boolean {
    return this.initialized
  }

  get workspaceRuntime():
    WorkspaceRuntime | null {
    return this.runtime
  }

  initialize(): void {
    if (this.initialized) {
      return
    }

    this.runtime =
      workspaceRuntimeOwner.getRuntime(
        defaultWorkspaces,
      )

    this.initialized = true
  }

  dispose(): void {
    if (!this.initialized) {
      return
    }

    this.runtime = null
    this.initialized = false
  }
}
