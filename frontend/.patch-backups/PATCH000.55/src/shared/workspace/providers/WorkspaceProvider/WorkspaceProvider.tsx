import {
  useCallback,
  useMemo,
  useState,
} from "react"

import {
  defaultWorkspaces,
} from "../../config"

import {
  WorkspaceContext,
} from "../../context"

import type {
  Workspace,
  WorkspaceContextValue,
  WorkspaceProviderProps,
} from "../../contracts"

import {
  WorkspaceRegistry,
} from "../../registry"

import {
  WorkspaceService,
} from "../../services"

export function WorkspaceProvider({
  children,
  workspaces = defaultWorkspaces,
  initialWorkspaceId,
}: WorkspaceProviderProps) {
  const service =
    useMemo(
      () => {
        const registry =
          new WorkspaceRegistry()

        for (const workspace of workspaces) {
          registry.register(workspace)
        }

        return new WorkspaceService(
          registry,
        )
      },
      [workspaces],
    )

  const [
    activeWorkspace,
    setActiveWorkspace,
  ] = useState<Workspace | null>(
    () => {
      if (!initialWorkspaceId) {
        return null
      }

      return service.select(
        initialWorkspaceId,
      )
    },
  )

  const selectWorkspace =
    useCallback(
      (
        workspaceId: string,
      ) => {
        setActiveWorkspace(
          service.select(
            workspaceId,
          ),
        )
      },
      [service],
    )

  const value =
    useMemo<WorkspaceContextValue>(
      () => ({
        workspaces:
          service.list(),
        activeWorkspace,
        selectWorkspace,
      }),
      [
        service,
        activeWorkspace,
        selectWorkspace,
      ],
    )

  return (
    <WorkspaceContext.Provider
      value={value}
    >
      {children}
    </WorkspaceContext.Provider>
  )
}
