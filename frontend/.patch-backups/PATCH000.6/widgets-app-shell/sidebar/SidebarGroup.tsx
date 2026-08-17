import type { MenuItem } from "@/shared/navigation"

import { SidebarItem } from "./SidebarItem"

interface Props{

    items:MenuItem[]

    collapsed:boolean

}

export function SidebarGroup({

    items,

    collapsed

}:Props){

    return(

        <>

            {items.map(item=>(

                <SidebarItem

                    key={item.id}

                    item={item}

                    collapsed={collapsed}

                />

            ))}

        </>

    )

}
