import { cn } from "@/lib/utils"

import type { FormFieldProps } from "./FormField.types"

export function FormField({
  label,
  required,
  helperText,
  error,
  children,
}: FormFieldProps) {
  return (
    <div className="space-y-2">
      {label && (
        <label
          className={cn(
            "text-sm font-medium",
            error && "text-destructive"
          )}
        >
          {label}

          {required && (
            <span className="ml-1 text-destructive">*</span>
          )}
        </label>
      )}

      {children}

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
