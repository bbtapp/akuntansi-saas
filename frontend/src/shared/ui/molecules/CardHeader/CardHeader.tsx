import type {
    CardHeaderProps
} from "./CardHeader.types"

export function CardHeader({

    children,

    ...props

}: CardHeaderProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
