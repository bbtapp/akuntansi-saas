import {
  useMemo,
  type ReactNode,
} from "react"

import { NavigationContext } from "../../context"
import { NavigationService } from "../../navigation.service"

interface NavigationProviderProps {
  children: ReactNode
}

export function NavigationProvider({
  children,
}: NavigationProviderProps) {
  const menus = useMemo(
    () => NavigationService.getNavigation(),
    [],
  )

  return (
    <NavigationContext.Provider
      value={{
        menus,
      }}
    >
      {children}
    </NavigationContext.Provider>
  )
}
