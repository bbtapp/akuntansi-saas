import { Input as PrimitiveInput } from "@/components/ui/input"
import { cn } from "@/lib/utils"

import { hasError } from "./Input.utils"
import type { InputProps } from "./Input.types"

export function Input({
  label,
  helperText,
  error,
  startIcon,
  endIcon,
  fullWidth = false,
  className,
  ...props
}: InputProps) {
  return (
    <div className={cn("space-y-1", fullWidth && "w-full")}>
      {label && (
        <label className="text-sm font-medium">
          {label}
        </label>
      )}

      <div className="relative">
        {startIcon && (
          <div className="absolute left-3 top-1/2 -translate-y-1/2">
            {startIcon}
          </div>
        )}

        <PrimitiveInput
          className={cn(
            startIcon && "pl-9",
            endIcon && "pr-9",
            hasError(error) && "border-destructive",
            className
          )}
          {...props}
        />

        {endIcon && (
          <div className="absolute right-3 top-1/2 -translate-y-1/2">
            {endIcon}
          </div>
        )}
      </div>

      {error ? (
        <p className="text-sm text-destructive">
          {error}
        </p>
      ) : helperText ? (
        <p className="text-sm text-muted-foreground">
          {helperText}
        </p>
      ) : null}
    </div>
  )
}