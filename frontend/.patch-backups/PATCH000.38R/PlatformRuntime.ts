import {
  PlatformBootstrap,
} from "../bootstrap"

export class PlatformRuntime {
  readonly bootstrap: PlatformBootstrap

  private started = false

  constructor(
    bootstrap: PlatformBootstrap =
      new PlatformBootstrap(),
  ) {
    this.bootstrap = bootstrap
  }

  get isStarted(): boolean {
    return this.started
  }

  async start(): Promise<void> {
    if (this.started) {
      return
    }

    await this.bootstrap.initialize()

    this.started = true
  }

  async stop(): Promise<void> {
    if (!this.started) {
      return
    }

    await this.bootstrap.dispose()

    this.started = false
  }
}
