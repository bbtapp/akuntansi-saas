import type { ComponentProps } from "react"

export interface SearchBarProps
  extends ComponentProps<"input"> {
  loading?: boolean
}
