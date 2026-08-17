import { usePermission } from "@/shared/permissions"

import { getEnabledModules } from "./module-runtime.service"

export function useModuleRuntime(){

    const{

        permissions

    }=usePermission()

    return{

        modules:getEnabledModules(

            permissions

        )

    }

}
