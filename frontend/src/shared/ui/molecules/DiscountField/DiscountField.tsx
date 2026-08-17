import type {
    DiscountFieldProps
} from "./DiscountField.types"

export function DiscountField({

    children,

    ...props

}: DiscountFieldProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
