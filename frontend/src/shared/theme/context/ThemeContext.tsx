import { createContext } from "react"

import type { Theme } from "../contracts/Theme"

export const ThemeContext =
  createContext<Theme | null>(null)
