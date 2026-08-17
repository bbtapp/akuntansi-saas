import { createContext } from "react"

import type { PlatformBootstrap } from "../bootstrap"

export const PlatformContext =
  createContext<PlatformBootstrap | null>(null)
