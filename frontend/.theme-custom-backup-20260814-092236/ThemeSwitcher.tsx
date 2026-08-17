import {
  Moon,
  Sun,
} from "lucide-react"

import {
  Button,
} from "@/components/ui/button"

import {
  useTheme,
} from "@/shared/theme"

import type {
  ThemeSwitcherProps,
} from "./ThemeSwitcher.types"

export function ThemeSwitcher({
  variant = "icon",
  className,
  ...props
}: ThemeSwitcherProps) {
  const {
    mode,
    toggle,
  } = useTheme()

  const nextMode =
    mode === "light"
      ? "dark"
      : "light"

  const label =
    mode === "light"
      ? "Light Theme"
      : "Dark Theme"

  const Icon =
    mode === "light"
      ? Moon
      : Sun

  if (variant === "label") {
    return (
      <button
        type="button"
        onClick={toggle}
        className={[
          "shrink-0 rounded px-2 py-1.5 transition-colors hover:bg-muted",
          className,
        ]
          .filter(Boolean)
          .join(" ")}
        aria-label={`Switch to ${nextMode} theme`}
        {...props}
      >
        {label}
      </button>
    )
  }

  return (
    <Button
      type="button"
      variant="ghost"
      size="icon"
      onClick={toggle}
      className={[
        "shrink-0",
        className,
      ]
        .filter(Boolean)
        .join(" ")}
      aria-label={`Switch to ${nextMode} theme`}
      {...props}
    >
      <Icon size={18} />
    </Button>
  )
}
