import { useWorkspace } from "@/shared/workspace"

export function useWorkspaceSwitcher(){

    const{

        current,

        workspaces,

        setCurrentWorkspace

    }=useWorkspace()

    return{

        current,

        workspaces,

        select:setCurrentWorkspace

    }

}
