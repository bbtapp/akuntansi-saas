import type {
    FilterPanelProps
} from "./FilterPanel.types"

export function FilterPanel({
    children,
    ...props
}: FilterPanelProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
