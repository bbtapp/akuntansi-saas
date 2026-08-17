import {
  useEffect,
  useMemo,
  useState,
} from "react"

import type {
  ReactNode,
} from "react"

import {
  ThemeContext,
} from "../../context"

import {
  ThemeService,
} from "../../services"

import type {
  CustomTheme,
  ThemeMode,
  ThemePreset,
} from "../../contracts"

interface ThemeProviderProps {
  children: ReactNode
}

export function ThemeProvider({
  children,
}: ThemeProviderProps) {
  const [preset, setPresetState] =
    useState<ThemePreset>(() =>
      ThemeService.load(),
    )

  const [custom, setCustomState] =
    useState<CustomTheme>(() =>
      ThemeService.loadCustom(),
    )

  const mode =
    ThemeService.getMode(preset)

  useEffect(() => {
    ThemeService.apply(
      preset,
      custom,
    )
  }, [preset, custom])

  const value = useMemo(
    () => ({
      mode,
      preset,
      custom,

      toggle() {
        setPresetState((current) => {
          const currentMode =
            ThemeService.getMode(current)

          const nextMode: ThemeMode =
            currentMode === "light"
              ? "dark"
              : "light"

          const nextPreset: ThemePreset =
            nextMode === "light"
              ? "light"
              : "dark"

          ThemeService.save(
            nextPreset,
          )

          return nextPreset
        })
      },

      setMode(nextMode: ThemeMode) {
        const nextPreset: ThemePreset =
          nextMode === "light"
            ? "light"
            : "dark"

        ThemeService.save(
          nextPreset,
        )

        setPresetState(
          nextPreset,
        )
      },

      setPreset(
        nextPreset: ThemePreset,
      ) {
        ThemeService.save(
          nextPreset,
        )

        setPresetState(
          nextPreset,
        )
      },

      setCustomTheme(
        nextTheme: CustomTheme,
      ) {
        ThemeService.saveCustom(
          nextTheme,
        )

        setCustomState(
          nextTheme,
        )

        setPresetState(
          "custom",
        )
      },
    }),
    [
      mode,
      preset,
      custom,
    ],
  )

  return (
    <ThemeContext.Provider
      value={value}
    >
      {children}
    </ThemeContext.Provider>
  )
}
