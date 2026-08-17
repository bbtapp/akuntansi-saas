import type { ComponentProps } from "react"

import { Radio as PrimitiveRadio } from "@/components/ui/radio"

export interface RadioProps
  extends ComponentProps<typeof PrimitiveRadio> {

  label?: string

  helperText?: string

  error?: string
}