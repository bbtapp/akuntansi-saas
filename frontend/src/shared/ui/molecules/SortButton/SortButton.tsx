import type {
    SortButtonProps
} from "./SortButton.types"

export function SortButton({

    children,

    ...props

}: SortButtonProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
