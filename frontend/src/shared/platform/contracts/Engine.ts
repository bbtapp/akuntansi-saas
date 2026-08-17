export interface Engine {
  readonly id: string
  readonly name: string

  initialize(): Promise<void> | void

  dispose?(): Promise<void> | void
}
