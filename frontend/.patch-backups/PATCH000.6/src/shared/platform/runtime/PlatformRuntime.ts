import { PlatformBootstrap } from "../bootstrap"

export class PlatformRuntime {

  constructor(
    readonly bootstrap = new PlatformBootstrap()
  ) {}

  async start() {

    await this.bootstrap.initialize()
  }

  async stop() {

    await this.bootstrap.dispose()
  }
}
