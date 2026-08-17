import {
  useContext,
} from "react"

import {
  WorkspaceContext,
} from "../../context"

import type {
  WorkspaceContextValue,
} from "../../contracts"

export function useWorkspace():
  WorkspaceContextValue {
  const context =
    useContext(WorkspaceContext)

  if (!context) {
    throw new Error(
      "useWorkspace must be used within WorkspaceProvider",
    )
  }

  return context
}
