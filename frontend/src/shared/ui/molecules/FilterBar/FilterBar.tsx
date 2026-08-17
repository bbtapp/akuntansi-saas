import type { FilterBarProps } from "./FilterBar.types"

export function FilterBar({
  children,
}: FilterBarProps) {
  return (
    <div className="flex flex-wrap items-center gap-2">
      {children}
    </div>
  )
}
