import { act } from "@testing-library/react"
import { render } from "@testing-library/react"

import {
  RouterProvider,
  createMemoryHistory,
} from "@tanstack/react-router"

import { router } from "@/app/bootstrap/router"

import { PlatformProvider } from "@/shared/platform"
import { WorkspaceProvider } from "@/shared/workspace"
import { ThemeProvider } from "@/shared/theme"

describe("AppShell", () => {
  it("renders runtime AppShell", async () => {

    router.update({
      history: createMemoryHistory({
        initialEntries: ["/"],
      }),
    })

    await act(async () => {
      render(
        <PlatformProvider>
          <WorkspaceProvider>
            <ThemeProvider>
              <RouterProvider router={router} />
            </ThemeProvider>
          </WorkspaceProvider>
        </PlatformProvider>,
      )

      await router.load()
    })
  })
})
