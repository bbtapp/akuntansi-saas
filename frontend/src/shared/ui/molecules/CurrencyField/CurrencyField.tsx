import type {
    CurrencyFieldProps
} from "./CurrencyField.types"

export function CurrencyField({

    children,

    ...props

}: CurrencyFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
