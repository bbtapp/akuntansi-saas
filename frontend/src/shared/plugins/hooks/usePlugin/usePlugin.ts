import { useContext } from "react"

import { PluginContext } from "../../context"

export function usePlugin() {

  const context = useContext(PluginContext)

  if (!context) {
    throw new Error(
      "usePlugin must be used inside PluginProvider"
    )
  }

  return context
}
