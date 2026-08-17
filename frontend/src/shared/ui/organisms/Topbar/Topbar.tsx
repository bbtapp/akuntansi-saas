import type {
    TopbarProps
} from "./Topbar.types"

export function Topbar({
    children,
    ...props
}: TopbarProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
