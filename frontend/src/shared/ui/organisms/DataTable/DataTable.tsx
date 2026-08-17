import type {
    DataTableProps
} from "./DataTable.types"

export function DataTable({
    children,
    ...props
}: DataTableProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
