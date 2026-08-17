import type { ModuleDefinition } from "@/shared/modules"

export interface RuntimeState{

    theme:string

    workspace:string

    modules:ModuleDefinition[]

    menuCount:number

    role:string

}
