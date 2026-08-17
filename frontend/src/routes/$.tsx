import { useEffect, useState } from "react"
import { createFileRoute } from "@tanstack/react-router"
import { resolveIcon } from "@/shared/lib/icon"
import { resolveMenuComponent } from "@/shared/navigation/component-registry"


type ApiMenu = {
  id: number
  code: string
  title: string
  path: string | null
  icon: string | null
  parent_id: number | null
  enabled: boolean
  component: string | null
}


function getApiBaseUrl(): string {
  const value =
    import.meta.env.VITE_API_URL as string | undefined

  return (value ?? "").replace(/\/$/, "")
}

function normalizePath(path: string): string {
  const value = path.trim()

  if (!value) {
    return ""
  }

  return value.startsWith("/")
    ? value
    : `/${value}`
}

function DynamicMenuPage() {
  const { _splat } = Route.useParams()

  const pathname = normalizePath(
    _splat ?? "",
  )

  const [menu, setMenu] =
    useState<ApiMenu | null>(null)

  const [loading, setLoading] =
    useState(true)

  const [error, setError] =
    useState("")

  useEffect(() => {
    let active = true

    async function load() {
      try {
        setLoading(true)
        setError("")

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

        const menus =
          Array.isArray(payload)
            ? payload
            : payload?.data

        const found =
          (menus as ApiMenu[]).find(
            item =>
              item.enabled !== false &&
              normalizePath(
                item.path ?? "",
              ) === pathname,
          ) ?? null

        if (!active) {
          return
        }

        if (!found) {
          setError(
            "Menu tidak ditemukan.",
          )
        }

        setMenu(found)
      } catch {
        if (active) {
          setError(
            "Gagal memuat menu.",
          )
        }
      } finally {
        if (active) {
          setLoading(false)
        }
      }
    }

    load()

    return () => {
      active = false
    }
  }, [pathname])

  if (loading) {
    return (
      <div className="flex min-h-[60vh] items-center justify-center">
        <div className="rounded-2xl border border-border bg-card px-6 py-5 shadow-sm">
          Memuat menu...
        </div>
      </div>
    )
  }

  if (error || !menu) {
    return (
      <div className="flex min-h-[60vh] items-center justify-center p-6">
        <div className="w-full max-w-lg rounded-3xl border border-border bg-card p-8 text-center shadow-sm">
          <div className="mx-auto mb-4 flex h-14 w-14 items-center justify-center rounded-2xl bg-muted">
            <span className="text-2xl">
              ?
            </span>
          </div>

          <h1 className="text-2xl font-bold">
            Menu tidak ditemukan
          </h1>

          <p className="mt-2 text-sm text-muted-foreground">
            Route{" "}
            <span className="font-medium text-foreground">
              {pathname}
            </span>{" "}
            belum memiliki menu yang aktif.
          </p>
        </div>
      </div>
    )
  }

  const MenuIcon =
    resolveIcon(menu.icon ?? undefined)



    const ResolvedComponent =
      resolveMenuComponent(
        menu.component,
      )

    if (ResolvedComponent) {
      return <ResolvedComponent />
    }
  return (
    <div className="p-6 lg:p-8">
      <div className="mx-auto max-w-6xl">
        <div className="rounded-3xl border border-border bg-card p-8 shadow-sm">
          <div className="flex items-start gap-4">
            <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl bg-primary text-primary-foreground">
              {MenuIcon ? (
                <MenuIcon
                  size={26}
                />
              ) : (
                <span className="text-xl font-bold">
                  M
                </span>
              )}
            </div>

            <div className="min-w-0">
              <p className="text-xs font-semibold uppercase tracking-[0.18em] text-muted-foreground">
                Dynamic Menu
              </p>

              <h1 className="mt-1 text-3xl font-bold tracking-tight">
                {menu.title}
              </h1>

              <p className="mt-2 text-sm text-muted-foreground">
                {pathname}
              </p>
            </div>
          </div>

          <div className="mt-8 rounded-2xl border border-border bg-muted/40 p-5">
            <p className="text-sm font-medium">
              Menu berhasil terhubung ke Dynamic Route.
            </p>

            <p className="mt-1 text-sm text-muted-foreground">
              Halaman ini merupakan container
              sementara untuk menu yang dibuat
              secara dinamis dari Menu Management.
            </p>
          </div>
        </div>
      </div>
    </div>
  )
}

export const Route = createFileRoute(
  "/$",
)({
  component: DynamicMenuPage,
})
