import { getWorkspaceModules } from "./workspace-modules"

export function useWorkspaceModules(){

    return{

        modules:getWorkspaceModules()

    }

}
