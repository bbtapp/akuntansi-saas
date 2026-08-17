import type {
    SidebarProps
} from "./Sidebar.types"

export function Sidebar({
    children,
    ...props
}: SidebarProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
