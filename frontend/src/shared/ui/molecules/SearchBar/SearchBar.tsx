import { Search } from "lucide-react"

import { Input } from "@/shared/ui/atoms/Input"

import type { SearchBarProps } from "./SearchBar.types"

export function SearchBar({
  loading,
  className,
  ...props
}: SearchBarProps) {
  return (
    <div className="relative">
      <Search
        size={16}
        className="absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground"
      />

      <Input
        className={`pl-9 ${className ?? ""}`}
        placeholder="Search..."
        {...props}
      />

      {loading && (
        <div className="absolute right-3 top-1/2 -translate-y-1/2 text-xs">
          ...
        </div>
      )}
    </div>
  )
}
