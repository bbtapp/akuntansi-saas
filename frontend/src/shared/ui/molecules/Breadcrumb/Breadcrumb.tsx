import type {
    BreadcrumbProps
} from "./Breadcrumb.types"

export function Breadcrumb({

    children,

    ...props

}: BreadcrumbProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
