import type {
    ChartCardProps
} from "./ChartCard.types"

export function ChartCard({
    children,
    ...props
}: ChartCardProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
