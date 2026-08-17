import type {
  Engine,
} from "../../contracts"

export class WorkspaceEngine
  implements Engine {

  readonly id = "workspace"

  readonly name = "Workspace Engine"

  private initialized = false

  get isInitialized(): boolean {
    return this.initialized
  }

  initialize(): void {
    if (this.initialized) {
      return
    }

    this.initialized = true
  }

  dispose(): void {
    if (!this.initialized) {
      return
    }

    this.initialized = false
  }
}
