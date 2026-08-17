import { useAppRuntime } from "@/shared/runtime"

export function useHeaderRuntime(){

    const runtime = useAppRuntime()

    return{

        application:runtime.application,

        workspace:runtime.workspace,

        theme:runtime.theme

    }

}
