import {
    PropsWithChildren,
    createContext,
    useContext,
    useMemo
} from "react"

import { getApplication } from "@/shared/application"
import { getCurrentTheme } from "@/shared/theme"
import { getCurrentWorkspace } from "@/shared/workspace"
import { getModules } from "@/shared/modules"

interface AppRuntime{

    application:ReturnType<typeof getApplication>

    theme:ReturnType<typeof getCurrentTheme>

    workspace:ReturnType<typeof getCurrentWorkspace>

    modules:ReturnType<typeof getModules>

}

const RuntimeContext=createContext<AppRuntime|null>(null)

export function AppRuntimeProvider({

    children

}:PropsWithChildren){

    const runtime=useMemo(()=>({

        application:getApplication(),

        theme:getCurrentTheme(),

        workspace:getCurrentWorkspace(),

        modules:getModules()

    }),[])

    return(

        <RuntimeContext.Provider value={runtime}>

            {children}

        </RuntimeContext.Provider>

    )

}

export function useAppRuntime(){

    const runtime=useContext(RuntimeContext)

    if(!runtime){

        throw new Error(

            "AppRuntimeProvider is missing."

        )

    }

    return runtime

}
