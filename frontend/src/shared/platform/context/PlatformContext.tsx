import {
  createContext,
} from "react"

import type {
  PlatformContextValue,
} from "../contracts"

export const PlatformContext =
  createContext<PlatformContextValue | null>(
    null,
  )
