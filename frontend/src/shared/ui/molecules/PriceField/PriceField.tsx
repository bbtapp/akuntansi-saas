import type {
    PriceFieldProps
} from "./PriceField.types"

export function PriceField({

    children,

    ...props

}: PriceFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
