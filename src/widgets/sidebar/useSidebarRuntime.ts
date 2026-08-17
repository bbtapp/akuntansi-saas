import { useModuleRuntime } from "@/shared/modules"

export function useSidebarRuntime(){

    const{

        modules

    }=useModuleRuntime()

    return{

        modules

    }

}
