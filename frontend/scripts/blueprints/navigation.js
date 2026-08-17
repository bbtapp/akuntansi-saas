import { dispatch } from "../core/dispatcher.js"

export function navigationBlueprint() {

    console.log("🚀 Building Navigation Blueprint...\n")

    dispatch("navigation", "SidebarNavigation")
    dispatch("navigation", "TopNavigation")
    dispatch("navigation", "BreadcrumbNavigation")

    console.log("\n✅ Navigation Blueprint Finished")

}