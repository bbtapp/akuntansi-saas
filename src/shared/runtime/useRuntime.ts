import { useContext } from "react"

import { RuntimeContext } from "./runtime.context"

export function useRuntime() {

  return useContext(RuntimeContext)

}
