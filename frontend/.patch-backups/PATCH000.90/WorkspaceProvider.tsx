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
  WorkspaceId,
  WorkspaceProviderProps,
} from "../../contracts"

import {
  workspaceRuntimeOwner,
} from "../../runtime"

export function WorkspaceProvider({
  children,
  workspaces = defaultWorkspaces,
  initialWorkspaceId,
}: WorkspaceProviderProps) {
  const runtime =
    useMemo(
      () =>
        workspaceRuntimeOwner.getRuntime(
          workspaces,
        ),
      [workspaces],
    )

  const service =
    runtime.service

  const [
    activeWorkspace,
    setActiveWorkspace,
  ] = useState<Workspace | null>(
    () => {
      if (initialWorkspaceId) {
        return service.select(
          initialWorkspaceId,
        )
      }

      return service.getActive()
    },
  )

  const selectWorkspace =
    useCallback(
      (
        workspaceId: WorkspaceId,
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
