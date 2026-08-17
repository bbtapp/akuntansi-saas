import type { LayoutActions } from "./LayoutActions"
import type { LayoutState } from "./LayoutState"

export interface LayoutContextValue
  extends LayoutState,
    LayoutActions {}