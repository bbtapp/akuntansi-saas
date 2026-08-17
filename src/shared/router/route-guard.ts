import { hasPermission } from "@/shared/permissions"

export function canAccessRoute(

    permissions:string[],

    permission?:string

){

    if(!permission){

        return true

    }

    return hasPermission(

        permissions,

        permission

    )

}
