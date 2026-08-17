import type {
    NotificationMenuProps
} from "./NotificationMenu.types"

export function NotificationMenu({

    children,

    ...props

}: NotificationMenuProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
