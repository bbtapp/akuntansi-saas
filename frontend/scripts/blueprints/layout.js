import { dispatch } from "../core/dispatcher.js"

export function layoutBlueprint() {

    console.log("🚀 Building Layout Blueprint...\n")

    dispatch("layout", "AppShell")
    dispatch("layout", "DashboardLayout")
    dispatch("layout", "WorkspaceLayout")
    dispatch("layout", "AuthLayout")
    dispatch("layout", "EmptyLayout")

    console.log("\n✅ Layout Blueprint Finished")
}