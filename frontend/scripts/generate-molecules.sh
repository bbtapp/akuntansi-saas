#!/usr/bin/env bash

set -e

BASE="src/shared/ui/molecules"

echo "🚀 Creating Molecules..."

########################################
# FormField
########################################

mkdir -p "$BASE/FormField"

cat > "$BASE/FormField/FormField.types.ts" <<'EOF'
import type { ReactNode } from "react"

export interface FormFieldProps {
  label?: string

  required?: boolean

  helperText?: string

  error?: string

  children: ReactNode
}
EOF

cat > "$BASE/FormField/FormField.tsx" <<'EOF'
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
EOF

cat > "$BASE/FormField/index.ts" <<'EOF'
export { FormField } from "./FormField"

export type { FormFieldProps } from "./FormField.types"
EOF

########################################
# SearchBar
########################################

mkdir -p "$BASE/SearchBar"

cat > "$BASE/SearchBar/SearchBar.types.ts" <<'EOF'
import type { ComponentProps } from "react"

export interface SearchBarProps
  extends ComponentProps<"input"> {
  loading?: boolean
}
EOF

cat > "$BASE/SearchBar/SearchBar.tsx" <<'EOF'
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
EOF

cat > "$BASE/SearchBar/index.ts" <<'EOF'
export { SearchBar } from "./SearchBar"

export type { SearchBarProps } from "./SearchBar.types"
EOF

########################################
# FilterBar
########################################

mkdir -p "$BASE/FilterBar"

cat > "$BASE/FilterBar/FilterBar.types.ts" <<'EOF'
import type { ReactNode } from "react"

export interface FilterBarProps {
  children: ReactNode
}
EOF

cat > "$BASE/FilterBar/FilterBar.tsx" <<'EOF'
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
EOF

cat > "$BASE/FilterBar/index.ts" <<'EOF'
export { FilterBar } from "./FilterBar"

export type { FilterBarProps } from "./FilterBar.types"
EOF

########################################
# ActionBar
########################################

mkdir -p "$BASE/ActionBar"

cat > "$BASE/ActionBar/ActionBar.types.ts" <<'EOF'
import type { ReactNode } from "react"

export interface ActionBarProps {
  children: ReactNode
}
EOF

cat > "$BASE/ActionBar/ActionBar.tsx" <<'EOF'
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
EOF

cat > "$BASE/ActionBar/index.ts" <<'EOF'
export { ActionBar } from "./ActionBar"

export type { ActionBarProps } from "./ActionBar.types"
EOF

########################################
# Toolbar
########################################

mkdir -p "$BASE/Toolbar"

cat > "$BASE/Toolbar/Toolbar.types.ts" <<'EOF'
import type { ReactNode } from "react"

export interface ToolbarProps {
  left?: ReactNode

  center?: ReactNode

  right?: ReactNode
}
EOF

cat > "$BASE/Toolbar/Toolbar.tsx" <<'EOF'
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
EOF

cat > "$BASE/Toolbar/index.ts" <<'EOF'
export { Toolbar } from "./Toolbar"

export type { ToolbarProps } from "./Toolbar.types"
EOF

echo ""
echo "✅ Molecules generated successfully!"
echo ""
tree "$BASE"