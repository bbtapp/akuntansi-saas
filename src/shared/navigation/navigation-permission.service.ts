import { hasPermission } from "@/shared/permissions"

import { menus } from "./menu"

export function getVisibleMenus(

    permissions:string[]

){

    return menus.filter(menu=>{

        if(!("permission" in menu)){

            return true

        }

        const permission=(menu as any).permission

        if(!permission){

            return true

        }

        return hasPermission(

            permissions,

            permission

        )

    })

}
