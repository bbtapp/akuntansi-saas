export type PlatformStatus =
  | "idle"
  | "initializing"
  | "ready"
  | "disposing"
  | "disposed"
  | "error"

export interface PlatformState {
  status: PlatformStatus
  error: Error | null
}
