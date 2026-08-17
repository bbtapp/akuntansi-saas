import type { ComponentProps } from "react"

export type BadgeVariant =
  | "default"
  | "success"
  | "warning"
  | "danger"
  | "info"
  | "secondary"
  | "outline"

export interface BadgeProps
  extends ComponentProps<"span"> {
  variant?: BadgeVariant
}