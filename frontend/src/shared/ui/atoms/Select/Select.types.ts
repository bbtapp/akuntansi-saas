import type { ComponentProps } from "react"

import { Select as PrimitiveSelect } from "@/components/ui/select"

export interface SelectProps
  extends ComponentProps<typeof PrimitiveSelect> {

  label?: string

  helperText?: string

  error?: string

  fullWidth?: boolean
}