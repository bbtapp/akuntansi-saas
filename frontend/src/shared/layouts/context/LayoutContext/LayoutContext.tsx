import { createContext } from "react"

import type { LayoutContextValue } from "../../contracts"

export const LayoutContext = createContext<LayoutContextValue | undefined>(
  undefined,
)
