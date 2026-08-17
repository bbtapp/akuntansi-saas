import {
  createContext,
} from "react"

import type {
  WorkspaceContextValue,
} from "../contracts"

export const WorkspaceContext =
  createContext<WorkspaceContextValue | null>(
    null,
  )
