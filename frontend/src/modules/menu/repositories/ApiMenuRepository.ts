import type { Menu } from "../domain/Menu"
import type { MenuRepository } from "./MenuRepository"

type ApiPayload<T> = {
  data?: T
  message?: string
}

function getApiBaseUrl(): string {
  const value = import.meta.env.VITE_API_URL as string | undefined

  return (value ?? "").replace(/\/$/, "")
}

function buildUrl(path: string): string {
  return `${getApiBaseUrl()}${path}`
}

async function request<T>(
  path: string,
  options: RequestInit = {},
): Promise<T> {
  const response = await fetch(buildUrl(path), {
    ...options,
    headers: {
      Accept: "application/json",
      "Content-Type": "application/json",
      ...(options.headers ?? {}),
    },
  })

  const text = await response.text()

  let payload: unknown = null

  if (text) {
    try {
      payload = JSON.parse(text)
    } catch {
      throw new Error(
        `Menu API returned invalid JSON (${response.status})`,
      )
    }
  }

  if (!response.ok) {
    const message =
      typeof payload === "object" &&
      payload !== null &&
      "message" in payload
        ? String(
            (payload as { message?: unknown }).message ?? "",
          )
        : ""

    throw new Error(
      message ||
        `Menu API error: ${response.status} ${response.statusText}`,
    )
  }

  if (
    typeof payload === "object" &&
    payload !== null &&
    "data" in payload
  ) {
    return (
      payload as ApiPayload<T>
    ).data as T
  }

  return payload as T
}


function toApiMenu(menu: Menu): Record<string, unknown> {
  return {
    code: menu.id,
    title: menu.title,
    path: menu.path || null,
    icon: menu.icon || null,
    parent_id: menu.parentId ?? null,
    sort_order: menu.order ?? 0,
    level: 0,
    visible: true,
    enabled: menu.enabled ?? true,
    route: null,
    component: menu.component ?? null,
    module: null,
    permission_code: null,
    metadata: null,
  }
}

function fromApiMenu(data: Record<string, any>): Menu {
  return {
    id: String(data.id),
    title: data.title ?? "",
    path: data.path ?? "",
    icon: data.icon ?? "",
    parentId:
      data.parent_id === null || data.parent_id === undefined
        ? null
        : String(data.parent_id),
    order: data.sort_order ?? 0,
    enabled: data.enabled ?? true,
    component:
      data.component === null ||
      data.component === undefined ||
      data.component === ""
        ? null
        : String(data.component),
  }
}

export class ApiMenuRepository implements MenuRepository {
  async list(): Promise<Menu[]> {
    const data = await request<Record<string, any>[]>("/api/menus")
    return data.map(fromApiMenu)
  }

  async create(menu: Menu): Promise<void> {
    await request<Menu>("/api/menus", {
      method: "POST",
      body: JSON.stringify(toApiMenu(menu)),
    })
  }

  async update(menu: Menu): Promise<void> {
    await request<Menu>(`/api/menus/${menu.id}`, {
      method: "PUT",
      body: JSON.stringify(toApiMenu(menu)),
    })
  }

  async delete(id: string): Promise<void> {
    await request<void>(`/api/menus/${id}`, {
      method: "DELETE",
    })
  }
}
