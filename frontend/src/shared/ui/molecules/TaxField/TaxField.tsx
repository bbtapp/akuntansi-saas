import type {
    TaxFieldProps
} from "./TaxField.types"

export function TaxField({

    children,

    ...props

}: TaxFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
