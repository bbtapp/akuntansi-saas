import type {
  Engine,
} from "../../contracts"

export class CoreEngine
  implements Engine {

  readonly id = "core"

  readonly name = "Core Engine"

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
