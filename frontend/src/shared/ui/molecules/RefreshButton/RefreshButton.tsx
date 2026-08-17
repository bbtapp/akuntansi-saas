import type {
    RefreshButtonProps
} from "./RefreshButton.types"

export function RefreshButton({

    children,

    ...props

}: RefreshButtonProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
