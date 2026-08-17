import { usePermission } from "@/shared/permissions"

import { getVisibleMenus } from "./navigation-permission.service"

export function useNavigation(){

    const{

        permissions

    }=usePermission()

    return{

        menus:getVisibleMenus(

            permissions

        )

    }

}
