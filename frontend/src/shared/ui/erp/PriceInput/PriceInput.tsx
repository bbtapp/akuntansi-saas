import type { PriceInputProps } from "./PriceInput.types"

export function PriceInput({
    children,
    ...props
}: PriceInputProps){

    return (
        <div data-erp-component="PriceInput" {...props}>
            {children}
        </div>
    )

}
