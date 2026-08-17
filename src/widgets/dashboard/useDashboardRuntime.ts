import { useAppRuntime } from "@/shared/runtime"

export function useDashboardRuntime(){

    const runtime = useAppRuntime()

    return{

        application:runtime.application,

        workspace:runtime.workspace,

        modules:runtime.modules,

        theme:runtime.theme

    }

}
