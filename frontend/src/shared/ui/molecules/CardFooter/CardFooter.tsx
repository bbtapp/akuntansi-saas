import type {
    CardFooterProps
} from "./CardFooter.types"

export function CardFooter({

    children,

    ...props

}: CardFooterProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
