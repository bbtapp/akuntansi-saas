import { Checkbox as PrimitiveCheckbox } from "@/components/ui/checkbox"

import { cn } from "@/lib/utils"

import type { CheckboxProps } from "./Checkbox.types"

export function Checkbox({
  label,
  helperText,
  error,
  className,
  ...props
}: CheckboxProps) {
  return (
    <div className="space-y-2">
      <label className="flex items-center gap-2">
        <PrimitiveCheckbox
          className={cn(className)}
          {...props}
        />

        {label && (
          <span className="text-sm">
            {label}
          </span>
        )}
      </label>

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