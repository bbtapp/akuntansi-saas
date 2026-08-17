import type {
    SearchPanelProps
} from "./SearchPanel.types"

export function SearchPanel({
    children,
    ...props
}: SearchPanelProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
