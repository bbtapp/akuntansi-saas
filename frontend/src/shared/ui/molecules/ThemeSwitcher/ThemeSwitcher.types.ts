import type {
  ButtonHTMLAttributes,
} from "react"

export type ThemeSwitcherVariant =
  | "icon"
  | "label"

export interface ThemeSwitcherProps
  extends Omit<
    ButtonHTMLAttributes<HTMLButtonElement>,
    "children"
  > {
  variant?: ThemeSwitcherVariant
}
