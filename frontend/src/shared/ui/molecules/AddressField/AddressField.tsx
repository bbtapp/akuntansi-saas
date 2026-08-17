import type {
    AddressFieldProps
} from "./AddressField.types"

export function AddressField({

    children,

    ...props

}: AddressFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
