import { getCurrentWorkspace } from "./workspace.service"
import { getRegisteredModules } from "@/shared/modules"

export interface WorkspaceModule{

    workspaceId:string

    moduleId:string

}

export function getWorkspaceModules(){

    const workspace = getCurrentWorkspace()

    const modules = getRegisteredModules()

    return modules.map(module=>({

        workspaceId:workspace.id,

        moduleId:module.id

    }))

}
