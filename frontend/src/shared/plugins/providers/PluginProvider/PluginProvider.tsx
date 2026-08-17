import { useMemo, useState } from "react"

import { PluginContext } from "../../context"

import type { Plugin } from "../../contracts"

import type { PropsWithChildren } from "react"

export function PluginProvider({
  children,
}: PropsWithChildren) {

  const [plugins] = useState<Plugin[]>([])

  const value = useMemo(
    () => ({
      plugins,
    }),
    [plugins]
  )

  return (
    <PluginContext.Provider value={value}>
      {children}
    </PluginContext.Provider>
  )
}
