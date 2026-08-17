import type { ModuleDefinition } from "@/shared/modules"

export interface DashboardModule{

    id:string

    title:string

    version:string

}

export function mapModules(

    modules:ModuleDefinition[]

):DashboardModule[]{

    return modules.map(module=>({

        id:module.id,

        title:module.name,

        version:module.version

    }))

}
