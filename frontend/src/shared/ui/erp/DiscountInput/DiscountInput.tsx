import type { DiscountInputProps } from "./DiscountInput.types"

export function DiscountInput({
    children,
    ...props
}: DiscountInputProps){

    return (
        <div data-erp-component="DiscountInput" {...props}>
            {children}
        </div>
    )

}
