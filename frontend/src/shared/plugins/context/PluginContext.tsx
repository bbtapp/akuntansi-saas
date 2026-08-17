import { createContext } from "react"
import type { PluginContext as PluginContextValue } from "../contracts"

export const PluginContext =
  createContext<PluginContextValue | null>(null)
