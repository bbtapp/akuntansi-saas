import {
  Avatar as PrimitiveAvatar,
  AvatarImage,
  AvatarFallback,
} from "@/components/ui/avatar"

import { cn } from "@/lib/utils"

import { avatarSize } from "./Avatar.constants"

import type { AvatarProps } from "./Avatar.types"

export function Avatar({
  src,
  alt,
  fallback,
  size = "md",
  className,
  ...props
}: AvatarProps) {
  return (
    <PrimitiveAvatar
      className={cn(
        avatarSize[size],
        className
      )}
      {...props}
    >
      {src && (
        <AvatarImage
          src={src}
          alt={alt}
        />
      )}

      <AvatarFallback>
        {fallback}
      </AvatarFallback>
    </PrimitiveAvatar>
  )
}