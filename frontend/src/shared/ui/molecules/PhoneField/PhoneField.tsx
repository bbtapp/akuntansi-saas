import type {
    PhoneFieldProps
} from "./PhoneField.types"

export function PhoneField({

    children,

    ...props

}: PhoneFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
