import { PropsWithChildren, useMemo } from "react"

import { RuntimeContext } from "./runtime.context"

import { getCurrentTheme } from "@/shared/theme"
import { getCurrentWorkspace } from "@/shared/workspace"

export function RuntimeProvider({
  children,
}: PropsWithChildren) {

  const value = useMemo(() => {

    return {

      theme: getCurrentTheme().id,

      workspace: getCurrentWorkspace().id,

    }

  }, [])

  return (
    <RuntimeContext.Provider value={value}>
      {children}
    </RuntimeContext.Provider>
  )

}
