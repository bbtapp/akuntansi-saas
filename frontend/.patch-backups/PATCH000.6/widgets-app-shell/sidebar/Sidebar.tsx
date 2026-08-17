import { menus } from "@/shared/navigation"

import { useSidebarStore } from "@/shared/navigation/sidebar.store"

import { SidebarGroup } from "./SidebarGroup"

import { SidebarFooter } from "./SidebarFooter"

export function Sidebar(){

    const{

        collapsed,

        toggle

    }=useSidebarStore()

    return(

        <aside
            className={
                collapsed
                ? "flex h-screen w-20 flex-col border-r bg-background"
                : "flex h-screen w-72 flex-col border-r bg-background"
            }
        >

            <div className="flex items-center justify-between border-b p-4">

                {!collapsed &&

                    <strong>

                        ERP

                    </strong>

                }

                <button onClick={toggle}>

                    ☰

                </button>

            </div>

            <div className="flex-1 overflow-auto p-2">

                <SidebarGroup

                    items={menus}

                    collapsed={collapsed}

                />

            </div>

            <SidebarFooter/>

        </aside>

    )

}
