import type { ComponentProps } from "react"

import { Checkbox as PrimitiveCheckbox } from "@/components/ui/checkbox"

export interface CheckboxProps
  extends ComponentProps<typeof PrimitiveCheckbox> {

  label?: string

  helperText?: string

  error?: string
}