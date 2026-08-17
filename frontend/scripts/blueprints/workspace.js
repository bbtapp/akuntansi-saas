import { dispatch } from "../core/dispatcher.js"

export function workspaceBlueprint() {

    console.log("🚀 Building Workspace Blueprint...\n")

    dispatch("workspace", "WorkspaceSwitcher")
    dispatch("workspace", "WorkspaceCard")
    dispatch("workspace", "WorkspaceHeader")

    console.log("\n✅ Workspace Blueprint Finished")
}