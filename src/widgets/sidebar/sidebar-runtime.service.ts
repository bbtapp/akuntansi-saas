import { useSidebarRuntime } from "./useSidebarRuntime"

import { mapModulesToSidebar } from "./sidebar.mapper"

export function useSidebarMenus(){

    const{

        modules

    }=useSidebarRuntime()

    return mapModulesToSidebar(

        modules

    )

}
