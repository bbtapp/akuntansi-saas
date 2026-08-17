import type {
    MetricItemProps
} from "./MetricItem.types"

export function MetricItem({

    children,

    ...props

}: MetricItemProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
