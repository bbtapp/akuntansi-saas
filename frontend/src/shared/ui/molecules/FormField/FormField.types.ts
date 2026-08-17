import type { ReactNode } from "react"

export interface FormFieldProps {
  label?: string

  required?: boolean

  helperText?: string

  error?: string

  children: ReactNode
}
