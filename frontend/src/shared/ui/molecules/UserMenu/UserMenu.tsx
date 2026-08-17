import type {
    UserMenuProps
} from "./UserMenu.types"

export function UserMenu({

    children,

    ...props

}: UserMenuProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
