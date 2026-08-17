import * as React from "react"

import { cn } from "@/lib/utils"

export interface SwitchProps
  extends React.InputHTMLAttributes<HTMLInputElement> {}

export const Switch = React.forwardRef<
  HTMLInputElement,
  SwitchProps
>(({ className, ...props }, ref) => {
  return (
    <input
      ref={ref}
      type="checkbox"
      role="switch"
      className={cn(
        "h-5 w-9 cursor-pointer accent-primary",
        className
      )}
      {...props}
    />
  )
})

Switch.displayName = "Switch"