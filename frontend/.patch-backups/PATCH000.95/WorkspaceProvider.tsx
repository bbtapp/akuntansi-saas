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

  const [, setRevision] =
    useState(0)

  useState(
    () => {
      if (initialWorkspaceId) {
        service.select(
          initialWorkspaceId,
        )
      }

      return 0
    },
  )

  const selectWorkspace =
    useCallback(
      (
        workspaceId: WorkspaceId,
      ) => {
        service.select(
          workspaceId,
        )

        setRevision(
          revision =>
            revision + 1,
        )
      },
      [service],
    )

  const value =
    useMemo<WorkspaceContextValue>(
      () => ({
        workspaces:
          service.list(),

        activeWorkspace:
          service.getActive(),

        selectWorkspace,
      }),
      [
        service,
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
