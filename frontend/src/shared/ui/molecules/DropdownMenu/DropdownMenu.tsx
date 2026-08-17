import type {
    DropdownMenuProps
} from "./DropdownMenu.types"

export function DropdownMenu({

    children,

    ...props

}: DropdownMenuProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
