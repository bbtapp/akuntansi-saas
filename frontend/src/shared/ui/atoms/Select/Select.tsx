import { Select as PrimitiveSelect } from "@/components/ui/select"

import { cn } from "@/lib/utils"

import type { SelectProps } from "./Select.types"

export function Select({
  label,
  helperText,
  error,
  fullWidth,
  className,
  children,
  ...props
}: SelectProps) {
  return (
    <div className={cn("space-y-2", fullWidth && "w-full")}>
      {label && (
        <label className="text-sm font-medium">
          {label}
        </label>
      )}

      <PrimitiveSelect
        className={className}
        {...props}
      >
        {children}
      </PrimitiveSelect>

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