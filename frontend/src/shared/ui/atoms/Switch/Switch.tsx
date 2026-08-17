import { Switch as PrimitiveSwitch } from "@/components/ui/switch"

import { cn } from "@/lib/utils"

import type { SwitchProps } from "./Switch.types"

export function Switch({
  label,
  helperText,
  error,
  className,
  ...props
}: SwitchProps) {
  return (
    <div className="space-y-2">
      <label className="flex items-center gap-3">
        <PrimitiveSwitch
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