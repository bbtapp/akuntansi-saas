import type {
    PaginationControlsProps
} from "./PaginationControls.types"

export function PaginationControls({

    children,

    ...props

}: PaginationControlsProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
