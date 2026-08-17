import {
  PlatformBootstrap,
} from "../bootstrap"

export class PlatformRuntime {
  readonly bootstrap: PlatformBootstrap

  private started = false

  private lifecycle:
    Promise<void> = Promise.resolve()

  constructor(
    bootstrap: PlatformBootstrap =
      new PlatformBootstrap(),
  ) {
    this.bootstrap = bootstrap
  }

  get isStarted(): boolean {
    return this.started
  }

  start(): Promise<void> {
    const operation =
      this.lifecycle.then(
        async () => {
          if (this.started) {
            return
          }

          await this.bootstrap.initialize()

          this.started = true
        },
      )

    this.lifecycle =
      operation.catch(() => undefined)

    return operation
  }

  stop(): Promise<void> {
    const operation =
      this.lifecycle.then(
        async () => {
          if (!this.started) {
            return
          }

          try {
            await this.bootstrap.dispose()
          } finally {
            this.started = false
          }
        },
      )

    this.lifecycle =
      operation.catch(() => undefined)

    return operation
  }
}
