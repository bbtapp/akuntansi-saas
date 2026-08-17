import { getModules } from "./module.service"

export interface LoadedModule{

    id:string

    name:string

    version:string

}

export function loadModules():LoadedModule[]{

    return getModules().map(module=>({

        id:module.id,

        name:module.name,

        version:module.version

    }))

}
