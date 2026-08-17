import {
  useEffect,
  useRef,
  useState,
} from "react"

import {
  Check,
  Palette,
  Save,
  Sparkles,
  Trash2,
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
    "bg-gradient-to-br from-white to-slate-100 border-slate-200",
  dark:
    "bg-gradient-to-br from-slate-950 to-slate-800 border-slate-700",
  aurora:
    "bg-gradient-to-br from-violet-950 via-slate-900 to-cyan-950",
  emerald:
    "bg-gradient-to-br from-emerald-950 via-slate-900 to-teal-900",
  midnight:
    "bg-gradient-to-br from-black via-zinc-950 to-amber-950",
  ocean:
    "bg-gradient-to-br from-blue-950 via-slate-900 to-cyan-950",
  rose:
    "bg-gradient-to-br from-rose-100 via-white to-pink-50 border-rose-200",
  sunset:
    "bg-gradient-to-br from-orange-950 via-red-950 to-amber-900",
  forest:
    "bg-gradient-to-br from-green-950 via-emerald-950 to-lime-950",
  graphite:
    "bg-gradient-to-br from-zinc-950 via-zinc-900 to-zinc-800",
  corporate:
    "bg-gradient-to-br from-sky-50 via-white to-blue-100 border-blue-200",
  sapphire:
    "bg-gradient-to-br from-blue-950 via-indigo-950 to-sky-900",
  lavender:
    "bg-gradient-to-br from-violet-100 via-white to-purple-100 border-violet-200",
  copper:
    "bg-gradient-to-br from-zinc-950 via-orange-950 to-amber-900",
  arctic:
    "bg-gradient-to-br from-sky-50 via-white to-cyan-100 border-sky-200",
  cyberpunk:
    "bg-gradient-to-br from-fuchsia-950 via-black to-cyan-950",
  coffee:
    "bg-gradient-to-br from-stone-950 via-amber-950 to-stone-800",
  plum:
    "bg-gradient-to-br from-purple-950 via-fuchsia-950 to-slate-950",
  monochrome:
    "bg-gradient-to-br from-black via-zinc-900 to-white",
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
    savedThemes,
    setPreset,
    setCustomTheme,
    saveCustomTheme,
    deleteSavedTheme,
    applySavedTheme,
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
          savedThemes={savedThemes}
          setPreset={setPreset}
          updateCustom={updateCustom}
          saveCustomTheme={saveCustomTheme}
          deleteSavedTheme={
            deleteSavedTheme
          }
          applySavedTheme={
            applySavedTheme
          }
          placement={
            variant === "label"
              ? "up"
              : "down"
          }
        />
      )}
    </div>
  )
}

interface ThemePanelProps {
  preset: ThemePreset
  custom: CustomTheme
  savedThemes: ReturnType<
    typeof useTheme
  >["savedThemes"]
  setPreset: (
    preset: ThemePreset,
  ) => void
  updateCustom: (
    key: keyof CustomTheme,
    value: string,
  ) => void
  saveCustomTheme: (
    name: string,
    theme?: CustomTheme,
  ) => void
  deleteSavedTheme: (
    id: string,
  ) => void
  applySavedTheme: (
    id: string,
  ) => void
  placement: "up" | "down"
}

function ThemePanel({
  preset,
  custom,
  savedThemes,
  setPreset,
  updateCustom,
  saveCustomTheme,
  deleteSavedTheme,
  applySavedTheme,
  placement,
}: ThemePanelProps) {
  const [
    savedThemeName,
    setSavedThemeName,
  ] = useState("")

  const [
    activeSection,
    setActiveSection,
  ] = useState<
    "themes" | "custom" | "saved"
  >("themes")

  function handleSave() {
    const name =
      savedThemeName.trim()

    if (!name) {
      return
    }

    saveCustomTheme(
      name,
      custom,
    )

    setSavedThemeName("")

    setActiveSection("saved")
  }

  return (
    <div
      role="dialog"
      aria-label="Appearance settings"
      className={[
        "absolute right-0 z-[100]",
        placement === "down"
          ? "top-[calc(100%+10px)]"
          : "bottom-[calc(100%+10px)]",
        "w-[min(94vw,440px)]",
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

        <div className="mt-4 grid grid-cols-3 rounded-xl bg-muted p-1">
          {[
            ["themes", "Themes"],
            ["custom", "Custom"],
            ["saved", "Saved"],
          ].map(
            ([id, label]) => (
              <button
                key={id}
                type="button"
                onClick={() =>
                  setActiveSection(
                    id as
                      | "themes"
                      | "custom"
                      | "saved",
                  )
                }
                className={[
                  "rounded-lg px-2 py-1.5 text-xs font-medium transition-all",
                  activeSection === id
                    ? "bg-background text-foreground shadow-sm"
                    : "text-muted-foreground hover:text-foreground",
                ].join(" ")}
              >
                {label}

                {id === "saved" &&
                  savedThemes.length >
                    0 && (
                    <span className="ml-1.5 rounded-full bg-primary/10 px-1.5 py-0.5 text-[9px] text-primary">
                      {savedThemes.length}
                    </span>
                  )}
              </button>
            ),
          )}
        </div>
      </div>

      <div className="max-h-[min(70vh,600px)] overflow-y-auto p-4">
        {activeSection ===
          "themes" && (
          <>
            <div className="mb-3 flex items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.12em] text-muted-foreground">
              Preset Themes
            </div>

            <div className="grid grid-cols-2 gap-3">
              {AVAILABLE_THEMES
                .filter(
                  (theme) =>
                    theme.id !==
                    "custom",
                )
                .map((theme) => {
                  const active =
                    preset === theme.id

                  return (
                    <button
                      key={theme.id}
                      type="button"
                      onClick={() =>
                        setPreset(
                          theme.id,
                        )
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
                          "relative h-16 overflow-hidden rounded-lg border",
                          THEME_PREVIEWS[
                            theme.id
                          ],
                        ].join(" ")}
                      >
                        <div className="absolute inset-2 rounded-md border border-white/15 bg-white/10 shadow-sm backdrop-blur-sm" />

                        {active && (
                          <div className="absolute right-2 top-2 flex size-5 items-center justify-center rounded-full bg-primary text-primary-foreground shadow">
                            <Check className="size-3" />
                          </div>
                        )}
                      </div>

                      <div className="mt-2 flex items-center gap-1.5">
                        {theme.id ===
                          "aurora" && (
                          <Sparkles className="size-3.5 text-primary" />
                        )}

                        <span className="truncate text-xs font-semibold">
                          {theme.name}
                        </span>
                      </div>

                      <div className="mt-0.5 line-clamp-1 text-[10px] text-muted-foreground">
                        {
                          theme.description
                        }
                      </div>
                    </button>
                  )
                })}
            </div>
          </>
        )}

        {activeSection ===
          "saved" && (
          <>
            <div className="mb-3 flex items-center justify-between">
              <div>
                <div className="text-sm font-semibold">
                  My Saved Themes
                </div>

                <div className="text-xs text-muted-foreground">
                  Your personal theme collection
                </div>
              </div>

              <Button
                type="button"
                size="sm"
                variant="outline"
                className="gap-1.5 rounded-lg"
                onClick={() =>
                  setActiveSection(
                    "custom",
                  )
                }
              >
                <Save className="size-3.5" />
                New
              </Button>
            </div>

            {savedThemes.length ===
              0 ? (
              <div className="rounded-2xl border border-dashed border-border bg-background/60 px-5 py-8 text-center">
                <div className="mx-auto mb-3 flex size-11 items-center justify-center rounded-2xl bg-primary/10 text-primary">
                  <Palette className="size-5" />
                </div>

                <div className="text-sm font-medium">
                  No saved themes yet
                </div>

                <div className="mx-auto mt-1 max-w-[260px] text-xs leading-5 text-muted-foreground">
                  Customize your colors and save a theme so you can reuse it anytime.
                </div>

                <Button
                  type="button"
                  size="sm"
                  className="mt-4 rounded-lg"
                  onClick={() =>
                    setActiveSection(
                      "custom",
                    )
                  }
                >
                  Create Theme
                </Button>
              </div>
            ) : (
              <div className="space-y-2">
                {savedThemes.map(
                  (saved) => (
                    <div
                      key={saved.id}
                      className="group flex items-center gap-3 rounded-xl border border-border bg-background p-2.5 transition-colors hover:bg-accent"
                    >
                      <div
                        className="size-10 shrink-0 rounded-lg border shadow-sm"
                        style={{
                          background:
                            `linear-gradient(135deg, ${saved.theme.primary}, ${saved.theme.background})`,
                        }}
                      />

                      <div className="min-w-0 flex-1">
                        <div className="truncate text-sm font-medium">
                          {saved.name}
                        </div>

                        <div className="text-[10px] text-muted-foreground">
                          Custom theme
                        </div>
                      </div>

                      <div className="flex items-center gap-1">
                        <Button
                          type="button"
                          size="sm"
                          variant={
                            preset ===
                            "custom"
                              ? "secondary"
                              : "outline"
                          }
                          className="h-8 rounded-lg px-2.5 text-xs"
                          onClick={() =>
                            applySavedTheme(
                              saved.id,
                            )
                          }
                        >
                          Apply
                        </Button>

                        <Button
                          type="button"
                          size="icon"
                          variant="ghost"
                          className="size-8 rounded-lg text-muted-foreground hover:text-destructive"
                          aria-label={`Delete ${saved.name}`}
                          onClick={() =>
                            deleteSavedTheme(
                              saved.id,
                            )
                          }
                        >
                          <Trash2 className="size-3.5" />
                        </Button>
                      </div>
                    </div>
                  ),
                )}
              </div>
            )}
          </>
        )}

        {activeSection ===
          "custom" && (
          <>
            <div className="mb-4">
              <div className="text-sm font-semibold">
                Create Your Theme
              </div>

              <div className="text-xs text-muted-foreground">
                Choose your own colors and save them as a reusable theme.
              </div>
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
                      onChange={(
                        event,
                      ) =>
                        updateCustom(
                          key,
                          event.target
                            .value,
                        )
                      }
                      className="size-7 cursor-pointer rounded-md border-0 bg-transparent p-0"
                      aria-label={`Choose ${label} color`}
                    />
                  </label>
                ),
              )}
            </div>

            <div className="mt-4">
              <label className="mb-1.5 block text-xs font-medium">
                Theme name
              </label>

              <input
                type="text"
                value={savedThemeName}
                onChange={(event) =>
                  setSavedThemeName(
                    event.target
                      .value,
                  )
                }
                onKeyDown={(event) => {
                  if (
                    event.key ===
                    "Enter"
                  ) {
                    handleSave()
                  }
                }}
                placeholder="My Company Theme"
                maxLength={40}
                className="h-10 w-full rounded-xl border border-input bg-background px-3 text-sm outline-none transition-all placeholder:text-muted-foreground focus:border-primary focus:ring-2 focus:ring-primary/20"
              />

              <div className="mt-1.5 text-[10px] text-muted-foreground">
                Your theme is saved locally to this browser.
              </div>
            </div>

            <Button
              type="button"
              className="mt-4 w-full gap-2 rounded-xl"
              disabled={
                !savedThemeName.trim()
              }
              onClick={handleSave}
            >
              <Save className="size-4" />
              Save Theme
            </Button>

            <button
              type="button"
              onClick={() =>
                setPreset("custom")
              }
              className={[
                "mt-2 w-full rounded-xl border border-border px-3 py-2.5",
                "text-xs font-medium text-muted-foreground",
                "transition-colors hover:bg-accent hover:text-foreground",
              ].join(" ")}
            >
              Use Custom Without Saving
            </button>
          </>
        )}
      </div>
    </div>
  )
}
