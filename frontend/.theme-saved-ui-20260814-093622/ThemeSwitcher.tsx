import {
  useEffect,
  useRef,
  useState,
} from "react"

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
  ThemePreset,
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

const THEME_PREVIEWS: Record<
  ThemePreset,
  string
> = {
  light:
    "bg-white border-slate-200",
  dark:
    "bg-slate-900 border-slate-700",
  aurora:
    "bg-gradient-to-br from-violet-950 via-slate-900 to-cyan-950",
  custom:
    "bg-background border-border",
}

export function ThemeSwitcher({
  variant = "icon",
  className,
  ...props
}: ThemeSwitcherProps) {
  const [open, setOpen] =
    useState(false)

  const containerRef =
    useRef<HTMLDivElement>(null)

  const {
    preset,
    custom,
    setPreset,
    setCustomTheme,
  } = useTheme()

  const currentCustom =
    custom ?? DEFAULT_CUSTOM

  useEffect(() => {
    if (!open) {
      return
    }

    function handlePointerDown(
      event: PointerEvent,
    ) {
      const target =
        event.target as Node

      if (
        containerRef.current &&
        !containerRef.current.contains(
          target,
        )
      ) {
        setOpen(false)
      }
    }

    function handleKeyDown(
      event: KeyboardEvent,
    ) {
      if (event.key === "Escape") {
        setOpen(false)
      }
    }

    document.addEventListener(
      "pointerdown",
      handlePointerDown,
    )

    document.addEventListener(
      "keydown",
      handleKeyDown,
    )

    return () => {
      document.removeEventListener(
        "pointerdown",
        handlePointerDown,
      )

      document.removeEventListener(
        "keydown",
        handleKeyDown,
      )
    }
  }, [open])

  function updateCustom(
    key: keyof CustomTheme,
    value: string,
  ) {
    setCustomTheme({
      ...currentCustom,
      [key]: value,
    })
  }

  return (
    <div
      ref={containerRef}
      className={[
        "relative shrink-0",
        className,
      ]
        .filter(Boolean)
        .join(" ")}
    >
      <Button
        type="button"
        variant="ghost"
        size={
          variant === "label"
            ? "sm"
            : "icon"
        }
        className={[
          variant === "label"
            ? "gap-2 rounded-lg"
            : "rounded-xl",
          "shrink-0 transition-all duration-200",
          "hover:bg-accent hover:shadow-sm",
        ].join(" ")}
        aria-label="Change appearance"
        aria-expanded={open}
        aria-haspopup="dialog"
        title={
          variant === "icon"
            ? "Appearance"
            : undefined
        }
        onClick={() =>
          setOpen((current) => !current)
        }
        {...props}
      >
        <Palette
          className={
            variant === "label"
              ? "size-4"
              : "size-[18px]"
          }
        />

        {variant === "label" && (
          <span>
            Appearance
          </span>
        )}
      </Button>

      {open && (
        <ThemePanel
          preset={preset}
          custom={currentCustom}
          setPreset={setPreset}
          updateCustom={updateCustom}
          placement={
            variant === "label"
              ? "up"
              : "down"
          }
          onClose={() =>
            setOpen(false)
          }
        />
      )}
    </div>
  )
}

interface ThemePanelProps {
  preset: ThemePreset
  custom: CustomTheme
  setPreset: (
    preset: ThemePreset,
  ) => void
  updateCustom: (
    key: keyof CustomTheme,
    value: string,
  ) => void
  placement: "up" | "down"
  onClose: () => void
}

function ThemePanel({
  preset,
  custom,
  setPreset,
  updateCustom,
  placement,
}: ThemePanelProps) {
  return (
    <div
      role="dialog"
      aria-label="Appearance settings"
      className={[
        "absolute right-0 z-[100]",
        placement === "down"
          ? "top-[calc(100%+10px)]"
          : "bottom-[calc(100%+10px)]",
        "w-[min(92vw,380px)]",
        "overflow-hidden rounded-2xl",
        "border border-border",
        "bg-card text-card-foreground",
        "shadow-2xl shadow-black/15",
        "backdrop-blur-xl",
        "animate-in fade-in-0 zoom-in-95 duration-150",
      ].join(" ")}
    >
      <div className="border-b border-border bg-background/80 px-5 py-4">
        <div className="flex items-center gap-3">
          <div className="flex size-9 items-center justify-center rounded-xl bg-primary/10 text-primary">
            <Palette className="size-4" />
          </div>

          <div className="min-w-0">
            <div className="text-sm font-semibold">
              Appearance
            </div>

            <div className="text-xs text-muted-foreground">
              Personalize your workspace
            </div>
          </div>
        </div>
      </div>

      <div className="max-h-[min(70vh,560px)] overflow-y-auto p-4">
        <div className="mb-3 flex items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.12em] text-muted-foreground">
          Themes
        </div>

        <div className="grid grid-cols-2 gap-3">
          {AVAILABLE_THEMES
            .filter(
              (theme) =>
                theme.id !== "custom",
            )
            .map((theme) => {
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
                    "group relative overflow-hidden rounded-xl border p-2 text-left transition-all duration-200",
                    "hover:-translate-y-0.5 hover:shadow-md",
                    active
                      ? "border-primary ring-2 ring-primary/20"
                      : "border-border",
                  ].join(" ")}
                >
                  <div
                    className={[
                      "relative h-20 overflow-hidden rounded-lg border",
                      THEME_PREVIEWS[
                        theme.id
                      ],
                    ].join(" ")}
                  >
                    {theme.id ===
                      "light" && (
                      <div className="absolute inset-3 rounded-md bg-white shadow-sm" />
                    )}

                    {theme.id ===
                      "dark" && (
                      <div className="absolute inset-3 rounded-md border border-slate-700 bg-slate-800" />
                    )}

                    {theme.id ===
                      "aurora" && (
                      <>
                        <div className="absolute -left-4 -top-4 size-16 rounded-full bg-violet-500/40 blur-xl" />
                        <div className="absolute -bottom-4 -right-4 size-16 rounded-full bg-cyan-400/30 blur-xl" />
                        <div className="absolute inset-3 rounded-md border border-white/10 bg-white/5 backdrop-blur-sm" />
                      </>
                    )}

                    {active && (
                      <div className="absolute right-2 top-2 flex size-6 items-center justify-center rounded-full bg-primary text-primary-foreground shadow">
                        <Check className="size-3.5" />
                      </div>
                    )}
                  </div>

                  <div className="mt-2 flex items-center gap-1.5">
                    {theme.id ===
                      "aurora" && (
                      <Sparkles className="size-3.5 text-primary" />
                    )}

                    <span className="text-xs font-semibold">
                      {theme.name}
                    </span>
                  </div>

                  <div className="mt-0.5 line-clamp-1 text-[10px] text-muted-foreground">
                    {theme.description}
                  </div>
                </button>
              )
            })}
        </div>

        <div className="mt-5 border-t border-border pt-4">
          <div className="mb-3 flex items-center justify-between">
            <div>
              <div className="text-sm font-semibold">
                Custom
              </div>

              <div className="text-xs text-muted-foreground">
                Create your own appearance
              </div>
            </div>

            {preset === "custom" && (
              <div className="flex items-center gap-1 rounded-full bg-primary/10 px-2 py-1 text-[10px] font-medium text-primary">
                <Check className="size-3" />
                Active
              </div>
            )}
          </div>

          <div className="grid grid-cols-2 gap-2">
            {CUSTOM_FIELDS.map(
              ({ key, label }) => (
                <label
                  key={key}
                  className="group flex cursor-pointer items-center justify-between rounded-xl border border-border bg-background px-3 py-2.5 transition-colors hover:bg-accent"
                >
                  <span className="text-xs text-muted-foreground">
                    {label}
                  </span>

                  <input
                    type="color"
                    value={custom[key]}
                    onChange={(event) =>
                      updateCustom(
                        key,
                        event.target.value,
                      )
                    }
                    className="size-7 cursor-pointer rounded-md border-0 bg-transparent p-0"
                    aria-label={`Choose ${label} color`}
                  />
                </label>
              ),
            )}
          </div>

          <button
            type="button"
            onClick={() =>
              setPreset("custom")
            }
            className={[
              "mt-3 flex w-full items-center justify-center gap-2 rounded-xl px-3 py-2.5",
              "bg-primary text-sm font-medium text-primary-foreground",
              "transition-all duration-200 hover:opacity-90 hover:shadow-md",
            ].join(" ")}
          >
            <Palette className="size-4" />
            Use Custom Theme
          </button>
        </div>
      </div>
    </div>
  )
}
