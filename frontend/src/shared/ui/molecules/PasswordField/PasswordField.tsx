import type {
    PasswordFieldProps
} from "./PasswordField.types"

export function PasswordField({

    children,

    ...props

}: PasswordFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
