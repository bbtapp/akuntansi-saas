import type {
    LoadingMessageProps
} from "./LoadingMessage.types"

export function LoadingMessage({

    children,

    ...props

}: LoadingMessageProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
