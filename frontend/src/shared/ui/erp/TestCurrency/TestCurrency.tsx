import type { TestCurrencyProps } from "./TestCurrency.types"

export function TestCurrency({
    children,
    ...props
}: TestCurrencyProps){

    return (
        <div data-erp-component="TestCurrency" {...props}>
            {children}
        </div>
    )

}
