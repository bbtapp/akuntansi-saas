import type { ComponentProps } from "react"

import { Switch as PrimitiveSwitch } from "@/components/ui/switch"

export interface SwitchProps
  extends ComponentProps<typeof PrimitiveSwitch> {

  label?: string

  helperText?: string

  error?: string
}