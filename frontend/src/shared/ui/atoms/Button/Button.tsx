import { Loader2 } from "lucide-react"

import { Button as PrimitiveButton } from "@/components/ui/button"
import { cn } from "@/lib/utils"

import { getButtonDisabled } from "./Button.utils"
import { sizeMap, variantMap } from "./Button.constants"
import type { ButtonProps } from "./Button.types"

export function Button({
  children,
  variant = "primary",
  size = "md",
  loading = false,
  disabled,
  fullWidth = false,
  leftIcon,
  rightIcon,
  className,
  ...props
}: ButtonProps) {
  return (
    <PrimitiveButton
      variant={variantMap[variant]}
      size={sizeMap[size]}
      disabled={getButtonDisabled(disabled, loading)}
      className={cn(
        fullWidth && "w-full",
        className
      )}
      {...props}
    >
      {loading ? (
        <Loader2 className="size-4 animate-spin" />
      ) : (
        leftIcon
      )}

      {children}

      {!loading && rightIcon}
    </PrimitiveButton>
  )
}