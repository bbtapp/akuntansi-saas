import type {
  Workspace,
} from "../contracts"

export const defaultWorkspaces:
  readonly Workspace[] = [
    {
      id: "default",
      name: "Default Workspace",
      enabled: true,
    },
  ]
