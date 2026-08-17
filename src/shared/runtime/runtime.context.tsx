import { createContext } from "react"

export interface RuntimeContextValue {
  theme: string
  workspace: string
}

export const RuntimeContext = createContext<RuntimeContextValue>({
  theme: "light",
  workspace: "main"
})
