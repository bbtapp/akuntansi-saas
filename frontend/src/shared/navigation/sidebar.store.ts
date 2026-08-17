import { useState } from "react"

export function useSidebarStore() {

    const [collapsed,setCollapsed]=useState(false)

    function toggle(){

        setCollapsed(v=>!v)

    }

    return{

        collapsed,

        toggle

    }

}
