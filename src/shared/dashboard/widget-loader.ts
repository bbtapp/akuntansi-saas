import { getRegisteredModules } from "@/shared/modules"

export interface DashboardWidget{

    id:string

    title:string

    moduleId:string

}

export function loadDashboardWidgets():DashboardWidget[]{

    return getRegisteredModules()

        .filter(module=>module.dashboard)

        .map(module=>({

            id:`${module.id}-dashboard`,

            title:module.name,

            moduleId:module.id

        }))

}
