import { useMemo } from "react"

import { useLocation } from "react-router-dom"

import { menus } from "./menu"

export function useActiveNavigation(){

    const location = useLocation()

    return useMemo(()=>{

        const active = menus.find(menu=>{

            return menu.path === location.pathname

        })

        return{

            active,

            pathname:location.pathname

        }

    },[location.pathname])

}
