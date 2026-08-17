import type { MenuItem } from "@/shared/navigation"

interface Props{

    item:MenuItem

    collapsed:boolean

}

export function SidebarItem({

    item,

    collapsed

}:Props){

    return(

        <div
            className="flex cursor-pointer items-center rounded-md px-3 py-2 hover:bg-muted"
        >

            {!collapsed && item.title}

        </div>

    )

}
