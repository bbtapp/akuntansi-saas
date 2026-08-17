import { Loader2 } from "lucide-react"

import { cn } from "@/lib/utils"

import { spinnerSize } from "./Spinner.constants"

import type { SpinnerProps } from "./Spinner.types"

export function Spinner({
  size = "md",
  className,
  ...props
}: SpinnerProps) {
  return (
    <Loader2
      className={cn(
        "animate-spin",
        spinnerSize[size],
        className
      )}
      {...props}
    />
  )
}