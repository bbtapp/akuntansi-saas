export type WorkspaceId = string

export interface Workspace {
  readonly id: WorkspaceId
  readonly name: string
  readonly enabled: boolean
}
