import type {
    EmptyMessageProps
} from "./EmptyMessage.types"

export function EmptyMessage({

    children,

    ...props

}: EmptyMessageProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
