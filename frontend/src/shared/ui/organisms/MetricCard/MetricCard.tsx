import type {
    MetricCardProps
} from "./MetricCard.types"

export function MetricCard({
    children,
    ...props
}: MetricCardProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
