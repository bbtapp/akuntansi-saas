import { useMemo } from "react"

import type { PropsWithChildren } from "react"

import { PlatformContext } from "../../context"

import { PlatformBootstrap } from "../../bootstrap"

export function PlatformProvider({
  children,
}: PropsWithChildren) {

  const platform = useMemo(
    () => new PlatformBootstrap(),
    []
  )

  return (
    <PlatformContext.Provider value={platform}>
      {children}
    </PlatformContext.Provider>
  )
}
