import { HeaderHost } from "../header"
import { SidebarHost } from "../sidebar"
import { WorkspaceHost } from "../workspace"
import { StatusBarHost } from "../statusbar"

export function WorkbenchHost() {
  return (
    <div className="flex h-screen flex-col bg-gray-100">

      <HeaderHost />

      <div className="flex flex-1 overflow-hidden">

        <SidebarHost />

        <WorkspaceHost />

      </div>

      <StatusBarHost />

    </div>
  )
}
