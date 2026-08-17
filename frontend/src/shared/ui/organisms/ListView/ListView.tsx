import type {
    ListViewProps
} from "./ListView.types"

export function ListView({
    children,
    ...props
}: ListViewProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
