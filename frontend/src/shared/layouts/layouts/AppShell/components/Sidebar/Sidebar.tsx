import { useLayout } from "@/shared/layouts"

import { SidebarLogo } from "./SidebarLogo"
import { SidebarContent } from "./SidebarContent"
import { SidebarFooter } from "./SidebarFooter"
import { SidebarCollapseButton } from "./SidebarCollapseButton"

export function Sidebar() {
  const { sidebarCollapsed } = useLayout()

  return (
    <aside
      className={
        sidebarCollapsed
          ? "flex w-20 flex-col border-r transition-all"
          : "flex w-64 flex-col border-r transition-all"
      }
    >
      <SidebarLogo />

      <SidebarContent />

      <div className="p-4">
        <SidebarCollapseButton />
      </div>

      <SidebarFooter />
    </aside>
  )
}
