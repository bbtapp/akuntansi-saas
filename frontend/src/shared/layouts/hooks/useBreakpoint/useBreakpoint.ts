import { useEffect, useState } from "react"

export type Viewport =
  | "mobile"
  | "tablet"
  | "desktop"

function resolveViewport(width: number): Viewport {
  if (width < 768) {
    return "mobile"
  }

  if (width < 1280) {
    return "tablet"
  }

  return "desktop"
}

export function useBreakpoint() {
  const [viewport, setViewport] = useState<Viewport>(
    resolveViewport(window.innerWidth),
  )

  useEffect(() => {
    function onResize() {
      setViewport(
        resolveViewport(window.innerWidth),
      )
    }

    window.addEventListener(
      "resize",
      onResize,
    )

    return () =>
      window.removeEventListener(
        "resize",
        onResize,
      )
  }, [])

  return viewport
}
