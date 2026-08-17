import { Textarea as PrimitiveTextarea } from "@/components/ui/textarea"

import { cn } from "@/lib/utils"

import type { TextareaProps } from "./Textarea.types"

export function Textarea({
  label,
  helperText,
  error,
  fullWidth,
  className,
  ...props
}: TextareaProps) {
  return (
    <div className={cn("space-y-2", fullWidth && "w-full")}>
      {label && (
        <label className="text-sm font-medium">
          {label}
        </label>
      )}

      <PrimitiveTextarea
        className={className}
        {...props}
      />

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