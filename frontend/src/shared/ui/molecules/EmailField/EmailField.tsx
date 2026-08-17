import type {
    EmailFieldProps
} from "./EmailField.types"

export function EmailField({

    children,

    ...props

}: EmailFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
