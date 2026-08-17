import type {
    PageHeaderProps
} from "./PageHeader.types"

export function PageHeader({
    children,
    ...props
}: PageHeaderProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
