import type { ToolbarProps } from "./Toolbar.types"

export function Toolbar({
  left,
  center,
  right,
}: ToolbarProps) {
  return (
    <div className="flex items-center justify-between gap-4">
      <div className="flex items-center gap-2">
        {left}
      </div>

      <div className="flex-1">
        {center}
      </div>

      <div className="flex items-center gap-2">
        {right}
      </div>
    </div>
  )
}
