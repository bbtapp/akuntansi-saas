import type {
    PaginationProps
} from "./Pagination.types"

export function Pagination({
    children,
    ...props
}: PaginationProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
