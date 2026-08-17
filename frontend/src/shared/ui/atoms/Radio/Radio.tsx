import { Radio as PrimitiveRadio } from "@/components/ui/radio"

import { cn } from "@/lib/utils"

import type { RadioProps } from "./Radio.types"

export function Radio({
  label,
  helperText,
  error,
  className,
  ...props
}: RadioProps) {
  return (
    <div className="space-y-2">
      <label className="flex items-center gap-2">
        <PrimitiveRadio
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