import { cn } from "@/lib/utils"

import { cardClass } from "./Card.constants"
import type { CardProps } from "./Card.types"

export function Card({
  heading,
  subheading,
  footer,
  loading,
  className,
  children,
  ...props
}: CardProps) {
  return (
    <div
      className={cn(cardClass.root, className)}
      {...props}
    >
      {(heading || subheading) && (
        <div className={cardClass.header}>
          {heading && (
            <h3 className="text-lg font-semibold">
              {heading}
            </h3>
          )}

          {subheading && (
            <p className="text-sm text-muted-foreground">
              {subheading}
            </p>
          )}
        </div>
      )}

      <div className={cardClass.content}>
        {loading ? (
          <div className="text-muted-foreground">
            Loading...
          </div>
        ) : (
          children
        )}
      </div>

      {footer && (
        <div className={cardClass.footer}>
          {footer}
        </div>
      )}
    </div>
  )
}