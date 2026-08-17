import { modules } from "./module.registry"

export function getModules(){

    return modules

}

export function getModule(

    id:string

){

    return modules.find(

        module=>module.id===id

    )

}
