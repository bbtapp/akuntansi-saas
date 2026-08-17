import type {
    EmptyStateProps
} from "./EmptyState.types"

export function EmptyState({
    children,
    ...props
}: EmptyStateProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
