import type { ComponentProps } from "react"

export type SpinnerSize =
  | "sm"
  | "md"
  | "lg"

export interface SpinnerProps
  extends ComponentProps<"svg"> {

  size?: SpinnerSize
}