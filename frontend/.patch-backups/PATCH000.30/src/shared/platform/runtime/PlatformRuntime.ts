import { PlatformBootstrap } from "../bootstrap"

export class PlatformRuntime {
  readonly bootstrap: PlatformBootstrap

  constructor(
    bootstrap: PlatformBootstrap = new PlatformBootstrap(),
  ) {
    this.bootstrap = bootstrap
  }

  async start() {
    await this.bootstrap.initialize()
  }

  async stop() {
    await this.bootstrap.dispose()
  }
}
