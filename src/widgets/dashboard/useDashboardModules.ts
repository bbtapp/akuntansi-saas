import { useModuleRuntime } from "@/shared/modules"

import { mapModules } from "./dashboard-module.mapper"

export function useDashboardModules(){

    const{

        modules

    }=useModuleRuntime()

    return{

        modules:mapModules(

            modules

        )

    }

}
