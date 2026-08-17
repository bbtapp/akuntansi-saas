import { getModules } from "./module.service"

export function useModules(){

    return{

        modules:getModules()

    }

}
