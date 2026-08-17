import { useDashboardRuntime } from "./useDashboardRuntime"

export function useDashboardModel(){

    const runtime = useDashboardRuntime()

    return{

        title:runtime.application.name,

        version:runtime.application.version,

        workspace:runtime.workspace.name,

        theme:runtime.theme.name,

        totalModules:runtime.modules.length,

        modules:runtime.modules

    }

}
