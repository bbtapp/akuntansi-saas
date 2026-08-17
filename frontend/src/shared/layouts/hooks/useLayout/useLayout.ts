import { useContext } from "react"

import { LayoutContext } from "../../context"

export function useLayout() {
  const context = useContext(LayoutContext)

  if (context === undefined) {
    throw new Error(
      "useLayout must be used inside LayoutProvider."
    )
  }

  return context
}
