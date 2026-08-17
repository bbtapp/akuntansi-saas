import type {
    StatCardProps
} from "./StatCard.types"

export function StatCard({
    children,
    ...props
}: StatCardProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
