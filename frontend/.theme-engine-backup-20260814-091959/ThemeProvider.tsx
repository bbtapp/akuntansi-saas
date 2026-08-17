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
  ThemeMode,
} from "../../contracts"

interface ThemeProviderProps {
  children: ReactNode
}

export function ThemeProvider({
  children,
}: ThemeProviderProps) {
  const [mode, setModeState] =
    useState<ThemeMode>(() =>
      ThemeService.load(),
    )

  useEffect(() => {
    ThemeService.apply(mode)
  }, [mode])

  const value = useMemo(
    () => ({
      mode,

      toggle() {
        setModeState((current) => {
          const next =
            current === "light"
              ? "dark"
              : "light"

          ThemeService.save(next)

          return next
        })
      },

      setMode(next: ThemeMode) {
        ThemeService.save(next)
        setModeState(next)
      },
    }),
    [mode],
  )

  return (
    <ThemeContext.Provider value={value}>
      {children}
    </ThemeContext.Provider>
  )
}
