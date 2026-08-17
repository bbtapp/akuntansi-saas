import { getRegisteredModules } from "@/shared/modules"

export interface NavigationItem{
    id:string
    title:string
    path:string
    icon?:string
}

export function buildNavigation():NavigationItem[]{

    return getRegisteredModules().map(module=>({

        id:module.id,

        title:module.name,

        path:`/${module.id}`,

        icon:module.icon

    }))

}
