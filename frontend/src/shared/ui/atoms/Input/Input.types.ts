import type { ComponentProps, ReactNode } from "react"
import { Input as PrimitiveInput } from "@/components/ui/input"

export type PrimitiveInputProps = ComponentProps<typeof PrimitiveInput>

export interface InputProps
  extends PrimitiveInputProps {

  label?: string

  helperText?: string

  error?: string

  startIcon?: ReactNode

  endIcon?: ReactNode

  fullWidth?: boolean
}