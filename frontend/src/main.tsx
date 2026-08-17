import { StrictMode } from "react"
import { createRoot } from "react-dom/client"

import {
  RouterProvider,
} from "@tanstack/react-router"

import "./index.css"

import {
  router,
} from "@/app/bootstrap/router"

import {
  PlatformProvider,
} from "@/shared/platform"

import {
  WorkspaceProvider,
} from "@/shared/workspace"

import {
  ThemeProvider,
} from "@/shared/theme"

createRoot(
  document.getElementById("root")!,
).render(
  <StrictMode>
    <PlatformProvider>
      <WorkspaceProvider>
        <ThemeProvider>
          <RouterProvider router={router} />
        </ThemeProvider>
      </WorkspaceProvider>
    </PlatformProvider>
  </StrictMode>,
)
