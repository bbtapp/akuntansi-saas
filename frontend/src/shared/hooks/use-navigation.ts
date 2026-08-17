import {
  useEffect,
  useState,
} from "react"

import {
  buildNavigationFromMenus,
  NavigationService,
} from "@/shared/navigation/navigation.service"

import type { NavigationItem } from "@/shared/navigation/contracts"
import { MENU_CHANGED_EVENT } from "@/modules/menu/store/MenuStore"

type ApiMenu = {
  id: string
  title: string
  path: string
  icon: string
  parentId: string | null
  order: number
  enabled: boolean
  component?: string | null
}

function getApiBaseUrl(): string {
  const value =
    import.meta.env.VITE_API_URL as
      | string
      | undefined

  return (value ?? "").replace(
    /\/$/,
    "",
  )
}

async function loadMenus(): Promise<ApiMenu[]> {
  const response =
    await fetch(
      `${getApiBaseUrl()}/api/menus`,
      {
        headers: {
          Accept:
            "application/json",
        },
      },
    )

  if (!response.ok) {
    throw new Error(
      `Menu API error: ${response.status}`,
    )
  }

  const payload =
    await response.json()

  const data =
    Array.isArray(payload)
      ? payload
      : payload?.data

  if (!Array.isArray(data)) {
    throw new Error(
      "Invalid Menu API response",
    )
  }

  return data.map(
    (
      item: Record<string, unknown>,
    ) => ({
      id: String(item.id),
      title:
        String(
          item.title ?? "",
        ),
      path:
        String(
          item.path ?? "",
        ),
      icon:
        String(
          item.icon ?? "",
        ),
      parentId:
        item.parent_id === null ||
        item.parent_id === undefined
          ? null
          : String(
              item.parent_id,
            ),
      order:
        Number(
          item.sort_order ?? 0,
        ),
      enabled:
        item.enabled !== false,
      component:
        item.component === null ||
        item.component === undefined ||
        item.component === ""
          ? null
          : String(item.component),
    }),
  )
}

export function useNavigation(): NavigationItem[] {
  const [
    navigation,
    setNavigation,
  ] = useState<NavigationItem[]>(
    () =>
      NavigationService.getNavigation(),
  )

  useEffect(() => {
    let active = true

    const refresh = () => {
      loadMenus()
        .then((menus) => {
          if (!active) {
            return
          }

          setNavigation(
            buildNavigationFromMenus(
              menus,
            ),
          )
        })
        .catch(() => {
          if (!active) {
            return
          }

          setNavigation(
            NavigationService.getNavigation(),
          )
        })
    }

    refresh()

    window.addEventListener(
      MENU_CHANGED_EVENT,
      refresh,
    )

    return () => {
      active = false

      window.removeEventListener(
        MENU_CHANGED_EVENT,
        refresh,
      )
    }
  }, [])

  return navigation
}
