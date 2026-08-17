import type {
    TreeViewProps
} from "./TreeView.types"

export function TreeView({
    children,
    ...props
}: TreeViewProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
