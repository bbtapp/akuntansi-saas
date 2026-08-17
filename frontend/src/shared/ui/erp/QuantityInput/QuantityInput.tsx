import type { QuantityInputProps } from "./QuantityInput.types"

export function QuantityInput({
    children,
    ...props
}: QuantityInputProps){

    return (
        <div data-erp-component="QuantityInput" {...props}>
            {children}
        </div>
    )

}
