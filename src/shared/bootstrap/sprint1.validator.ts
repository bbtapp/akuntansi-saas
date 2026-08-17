import { getModules } from "@/shared/modules"
import { getApplication } from "@/shared/application"
import { getCurrentTheme } from "@/shared/theme"
import { getCurrentWorkspace } from "@/shared/workspace"

export interface SprintValidationResult{

    success:boolean

    errors:string[]

}

export function validateSprint1():SprintValidationResult{

    const errors:string[]=[]

    if(!getApplication()){

        errors.push("Application Manifest missing")

    }

    if(getModules().length===0){

        errors.push("No registered modules")

    }

    if(!getCurrentTheme()){

        errors.push("Theme Runtime unavailable")

    }

    if(!getCurrentWorkspace()){

        errors.push("Workspace Runtime unavailable")

    }

    return{

        success:errors.length===0,

        errors

    }

}
