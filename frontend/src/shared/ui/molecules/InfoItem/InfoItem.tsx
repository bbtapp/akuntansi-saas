import type {
    InfoItemProps
} from "./InfoItem.types"

export function InfoItem({

    children,

    ...props

}: InfoItemProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
