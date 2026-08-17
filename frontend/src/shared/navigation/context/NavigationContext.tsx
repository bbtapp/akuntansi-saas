import { createContext } from "react"

import type { NavigationItem } from "../contracts"

export interface NavigationContextValue {
  menus: NavigationItem[]
}

export const NavigationContext =
  createContext<NavigationContextValue | undefined>(
    undefined,
  )
