import type {
    PageToolbarProps
} from "./PageToolbar.types"

export function PageToolbar({
    children,
    ...props
}: PageToolbarProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
