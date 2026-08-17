import type { ModuleDefinition } from "@/shared/modules"

export interface SidebarMenu{

    id:string

    title:string

}

export function mapModulesToSidebar(

    modules:ModuleDefinition[]

):SidebarMenu[]{

    return modules.map(module=>({

        id:module.id,

        title:module.name

    }))

}
