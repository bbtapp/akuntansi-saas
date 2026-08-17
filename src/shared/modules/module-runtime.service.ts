import { getModules } from "./module.service"
import { hasPermission } from "@/shared/permissions"

export function getEnabledModules(
    permissions: string[]
){

    return getModules().filter(module=>{

        if(!module.enabled){

            return false

        }

        if(!module.permission){

            return true

        }

        return hasPermission(

            permissions,

            module.permission

        )

    })

}
