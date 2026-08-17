import { getCurrentTheme } from "@/shared/theme"
import { getCurrentWorkspace } from "@/shared/workspace"
import { getModules } from "@/shared/modules"
import { menus } from "@/shared/navigation"
import { getRoles } from "@/shared/permissions"

export function createRuntime(){

    const role=getRoles()[0]

    return{

        theme:getCurrentTheme().id,

        workspace:getCurrentWorkspace().id,

        modules:getModules(),

        menuCount:menus.length,

        role:role.name

    }

}
