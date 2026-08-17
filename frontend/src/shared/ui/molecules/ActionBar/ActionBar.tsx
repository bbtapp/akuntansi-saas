import type { ActionBarProps } from "./ActionBar.types"

export function ActionBar({
  children,
}: ActionBarProps) {
  return (
    <div className="flex items-center gap-2">
      {children}
    </div>
  )
}
