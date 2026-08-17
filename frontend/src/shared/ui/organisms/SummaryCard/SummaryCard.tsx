import type {
    SummaryCardProps
} from "./SummaryCard.types"

export function SummaryCard({
    children,
    ...props
}: SummaryCardProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
