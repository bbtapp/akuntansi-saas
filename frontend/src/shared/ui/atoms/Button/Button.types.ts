import type { ComponentProps, ReactNode } from "react"
import { Button as PrimitiveButton } from "@/components/ui/button"

export type PrimitiveButtonProps = ComponentProps<typeof PrimitiveButton>

export type ButtonVariant =
  | "primary"
  | "secondary"
  | "outline"
  | "ghost"
  | "destructive"
  | "link"

export type ButtonSize =
  | "xs"
  | "sm"
  | "md"
  | "lg"
  | "icon"

export interface ButtonProps
  extends Omit<PrimitiveButtonProps, "variant" | "size"> {
  variant?: ButtonVariant
  size?: ButtonSize
  loading?: boolean
  fullWidth?: boolean
  leftIcon?: ReactNode
  rightIcon?: ReactNode
}