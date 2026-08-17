import {
  Check,
  Palette,
  Sparkles,
} from "lucide-react"

import {
  Button,
} from "@/components/ui/button"

import {
  useTheme,
} from "@/shared/theme"

import {
  AVAILABLE_THEMES,
} from "@/shared/theme/config/themes"

import type {
  CustomTheme,
} from "@/shared/theme/contracts"

import type {
  ThemeSwitcherProps,
} from "./ThemeSwitcher.types"

const DEFAULT_CUSTOM: CustomTheme = {
  primary: "#2563eb",
  background: "#f8fafc",
  surface: "#ffffff",
  text: "#0f172a",
  mutedText: "#64748b",
  border: "#e2e8f0",
}

const CUSTOM_FIELDS = [
  {
    key: "primary",
    label: "Accent",
  },
  {
    key: "background",
    label: "Background",
  },
  {
    key: "surface",
    label: "Surface",
  },
  {
    key: "text",
    label: "Text",
  },
  {
    key: "mutedText",
    label: "Muted",
  },
  {
    key: "border",
    label: "Border",
  },
] as const

export function ThemeSwitcher({
  variant = "icon",
  className,
  ...props
}: ThemeSwitcherProps) {
  const {
    preset,
    custom,
    setPreset,
    setCustomTheme,
  } = useTheme()

  const currentCustom =
    custom ?? DEFAULT_CUSTOM

  if (variant === "label") {
    return (
      <div
        className={[
          "w-full rounded-2xl border bg-card p-4",
          className,
        ]
          .filter(Boolean)
          .join(" ")}
      >
        <div className="mb-4 flex items-center gap-2">
          <Palette
            className="size-4"
          />
          <span className="font-medium">
            Appearance
          </span>
        </div>

        <div className="grid gap-2">
          {AVAILABLE_THEMES.map(
            (theme) => {
              const active =
                preset === theme.id

              return (
                <button
                  key={theme.id}
                  type="button"
                  onClick={() =>
                    setPreset(theme.id)
                  }
                  className={[
                    "flex items-center justify-between rounded-xl border px-3 py-3 text-left transition-all",
                    "hover:bg-accent",
                    active
                      ? "border-primary bg-primary/5"
                      : "border-border",
                  ].join(" ")}
                >
                  <div>
                    <div className="flex items-center gap-2 font-medium">
                      {theme.id ===
                        "aurora" && (
                        <Sparkles className="size-4" />
                      )}

                      {theme.name}
                    </div>

                    <div className="mt-0.5 text-xs text-muted-foreground">
                      {theme.description}
                    </div>
                  </div>

                  {active && (
                    <Check className="size-4 text-primary" />
                  )}
                </button>
              )
            },
          )}
        </div>

        <div className="mt-4 border-t pt-4">
          <div className="mb-3 text-sm font-medium">
            Customize
          </div>

          <div className="grid grid-cols-2 gap-3">
            {CUSTOM_FIELDS.map(
              ({ key, label }) => (
                <label
                  key={key}
                  className="flex items-center justify-between rounded-xl border bg-background px-3 py-2"
                >
                  <span className="text-xs text-muted-foreground">
                    {label}
                  </span>

                  <input
                    type="color"
                    value={
                      currentCustom[key]
                    }
                    onChange={(event) =>
                      setCustomTheme({
                        ...currentCustom,
                        [key]:
                          event.target.value,
                      })
                    }
                    className="size-7 cursor-pointer rounded-md border-0 bg-transparent p-0"
                    aria-label={`Choose ${label} color`}
                  />
                </label>
              ),
            )}
          </div>
        </div>
      </div>
    )
  }

  return (
    <Button
      type="button"
      variant="ghost"
      size="icon"
      onClick={() =>
        setPreset(
          preset === "light"
            ? "dark"
            : "light",
        )
      }
      className={[
        "shrink-0",
        className,
      ]
        .filter(Boolean)
        .join(" ")}
      aria-label="Change appearance"
      {...props}
    >
      <Palette className="size-[18px]" />
    </Button>
  )
}
