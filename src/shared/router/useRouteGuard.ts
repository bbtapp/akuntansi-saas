import { usePermission } from "@/shared/permissions"

import { canAccessRoute } from "./route-guard"

export function useRouteGuard(){

    const{

        permissions

    }=usePermission()

    function allow(

        permission?:string

    ){

        return canAccessRoute(

            permissions,

            permission

        )

    }

    return{

        allow

    }

}
