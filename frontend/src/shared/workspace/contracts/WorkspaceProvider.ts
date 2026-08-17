import type {
  PropsWithChildren,
} from "react"

import type {
  Workspace,
  WorkspaceId,
} from "./Workspace"

export interface WorkspaceProviderProps
  extends PropsWithChildren {
  readonly workspaces?: readonly Workspace[]
  readonly initialWorkspaceId?: WorkspaceId
}
