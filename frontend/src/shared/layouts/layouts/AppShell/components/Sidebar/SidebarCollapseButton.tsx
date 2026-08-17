import { useLayout } from "@/shared/layouts"

export function SidebarCollapseButton() {
  const { toggleSidebar } = useLayout()

  return (
    <button
      onClick={toggleSidebar}
      className="w-full rounded border px-3 py-2"
    >
      Toggle Sidebar
    </button>
  )
}
