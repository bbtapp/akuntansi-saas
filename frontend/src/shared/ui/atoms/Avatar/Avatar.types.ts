import type { ComponentProps } from "react"

export type AvatarSize =
  | "xs"
  | "sm"
  | "md"
  | "lg"
  | "xl"

export interface AvatarProps
  extends ComponentProps<"span"> {

  src?: string

  alt?: string

  fallback?: string

  size?: AvatarSize
}