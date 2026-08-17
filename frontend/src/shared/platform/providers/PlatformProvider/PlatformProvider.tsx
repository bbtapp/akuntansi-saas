import {
  useEffect,
  useMemo,
  useState,
} from "react"

import type {
  PropsWithChildren,
} from "react"

import {
  defaultManifests,
  PlatformBootstrap,
} from "../../bootstrap"

import {
  PlatformContext,
} from "../../context"

import type {
  PlatformContextValue,
  PlatformState,
} from "../../contracts"

import {
  PlatformRuntime,
} from "../../runtime"

const initialState: PlatformState = {
  status: "idle",
  error: null,
}

export function PlatformProvider({
  children,
}: PropsWithChildren) {
  const bootstrap = useMemo(
    () => {
      const instance =
        new PlatformBootstrap()

      instance.registerMany(
        defaultManifests,
      )

      return instance
    },
    [],
  )

  const runtime = useMemo(
    () => new PlatformRuntime(bootstrap),
    [bootstrap],
  )

  const [state, setState] =
    useState<PlatformState>(
      initialState,
    )

  useEffect(() => {
    let active = true

    const start = async () => {
      if (active) {
        setState({
          status: "initializing",
          error: null,
        })
      }

      try {
        await runtime.start()

        if (active) {
          setState({
            status: "ready",
            error: null,
          })
        }
      } catch (error) {
        if (active) {
          setState({
            status: "error",
            error:
              error instanceof Error
                ? error
                : new Error(
                    "Platform initialization failed",
                  ),
          })
        }
      }
    }

    void start()

    return () => {
      active = false

      void runtime.stop()
    }
  }, [runtime])

  const value =
    useMemo<PlatformContextValue>(
      () => ({
        services: {
          registry: bootstrap.registry,
          manager: bootstrap.manager,
        },
        state,
      }),
      [
        bootstrap,
        state,
      ],
    )

  return (
    <PlatformContext.Provider
      value={value}
    >
      {children}
    </PlatformContext.Provider>
  )
}
