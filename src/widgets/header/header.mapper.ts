import { useHeaderRuntime } from "./useHeaderRuntime"

export function useHeaderModel(){

    const{

        application,

        workspace,

        theme

    }=useHeaderRuntime()

    return{

        title:application.name,

        version:application.version,

        workspace:workspace.name,

        theme:theme.name

    }

}
