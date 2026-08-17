import { useAppRuntime } from "@/shared/runtime"

export function useAppShell(){

    const runtime = useAppRuntime()

    return{

        application:runtime.application,

        workspace:runtime.workspace,

        theme:runtime.theme,

        modules:runtime.modules

    }

}
