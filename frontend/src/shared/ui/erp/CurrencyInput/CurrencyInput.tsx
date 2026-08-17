import type { CurrencyInputProps } from "./CurrencyInput.types"

export function CurrencyInput({
    children,
    ...props
}: CurrencyInputProps){

    return (
        <div data-erp-component="CurrencyInput" {...props}>
            {children}
        </div>
    )

}
