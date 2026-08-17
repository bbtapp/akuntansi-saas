import type { ComponentProps } from "react"

import { Textarea as PrimitiveTextarea } from "@/components/ui/textarea"

export interface TextareaProps
  extends ComponentProps<typeof PrimitiveTextarea> {
  label?: string

  helperText?: string

  error?: string

  fullWidth?: boolean
}