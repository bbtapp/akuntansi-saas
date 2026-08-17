import type {
    QuantityFieldProps
} from "./QuantityField.types"

export function QuantityField({

    children,

    ...props

}: QuantityFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
