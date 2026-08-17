import { useMemo, useState } from "react"
import type { ReactNode } from "react"

import { ThemeContext } from "../../context/ThemeContext"
import { ThemeService } from "../../services/ThemeService"
import type { ThemeMode } from "../../contracts/Theme"

interface Props {
  children: ReactNode
}

export function ThemeProvider({ children }: Props) {

  const [mode, setMode] = useState<ThemeMode>(
    ThemeService.load()
  )

  const value = useMemo(() => ({
    mode,
    toggle() {
      const next = mode === "light" ? "dark" : "light"
      setMode(next)
      ThemeService.save(next)
    },
    setMode(next: ThemeMode) {
      setMode(next)
      ThemeService.save(next)
    }
  }), [mode])

  return (
    <ThemeContext.Provider value={value}>
      {children}
    </ThemeContext.Provider>
  )
}
