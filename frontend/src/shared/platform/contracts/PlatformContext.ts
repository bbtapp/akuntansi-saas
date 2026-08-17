import type { PlatformServices } from "./PlatformServices"
import type { PlatformState } from "./PlatformState"

export interface PlatformContextValue {
  services: PlatformServices
  state: PlatformState
}
