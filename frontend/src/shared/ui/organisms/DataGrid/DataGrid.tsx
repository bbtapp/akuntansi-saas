import type {
    DataGridProps
} from "./DataGrid.types"

export function DataGrid({
    children,
    ...props
}: DataGridProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
