import type {
    CardActionsProps
} from "./CardActions.types"

export function CardActions({

    children,

    ...props

}: CardActionsProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
