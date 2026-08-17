import {
  useCallback,
  useMemo,
  useState,
  useSyncExternalStore,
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

  const subscribe =
    useCallback(
      (
        listener: () => void,
      ) =>
        service.subscribe(
          listener,
        ),
      [service],
    )

  const getSnapshot =
    useCallback(
      () =>
        service.getSnapshot(),
      [service],
    )

  const revision =
    useSyncExternalStore(
      subscribe,
      getSnapshot,
      getSnapshot,
    )

  const selectWorkspace =
    useCallback(
      (
        workspaceId: WorkspaceId,
      ) => {
        service.select(
          workspaceId,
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
        revision,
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
