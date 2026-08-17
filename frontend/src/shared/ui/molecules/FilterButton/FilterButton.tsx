import type {
    FilterButtonProps
} from "./FilterButton.types"

export function FilterButton({

    children,

    ...props

}: FilterButtonProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
