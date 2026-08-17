import type { ComponentProps, ReactNode } from "react"

export interface CardProps extends ComponentProps<"div"> {
  heading?: ReactNode
  subheading?: ReactNode
  footer?: ReactNode
  loading?: boolean
}